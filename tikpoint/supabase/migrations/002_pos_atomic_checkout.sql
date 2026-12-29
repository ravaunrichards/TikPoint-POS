-- Inventory reservations keep pending electronic tenders from being treated as completed sales.
alter table public.pos_inventory
  add column if not exists quantity_reserved numeric(14,3) not null default 0
  check (quantity_reserved >= 0 and quantity_reserved <= quantity_on_hand);
alter table public.pos_stock_movements
  drop constraint if exists pos_stock_movements_movement_type_check;
alter table public.pos_stock_movements
  add constraint pos_stock_movements_movement_type_check
  check (movement_type in ('opening','purchase','sale','return','adjustment','transfer_in','transfer_out','reservation','reservation_release'));
alter table public.pos_tenders add column if not exists provider_event_id text;
create unique index if not exists pos_tenders_provider_event_unique
  on public.pos_tenders(provider_event_id) where provider_event_id is not null;

-- Trusted, atomic sale commit. Card/wallet tenders reserve stock and remain pending until a verified provider webhook confirms capture.
create or replace function public.pos_commit_sale(
  p_organization_id uuid,
  p_location_id uuid,
  p_register_id uuid,
  p_items jsonb,
  p_payment_method text,
  p_idempotency_key uuid,
  p_customer_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_user uuid := auth.uid();
  v_currency text;
  v_item jsonb;
  v_product record;
  v_inventory_id uuid;
  v_on_hand numeric(14,3);
  v_qty numeric(14,3);
  v_line_total bigint;
  v_subtotal bigint := 0;
  v_sale_id uuid;
  v_receipt text;
  v_sale_status text;
  v_tender_status text;
  v_existing public.pos_sales%rowtype;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','cashier']) then
    raise exception 'Not authorized to operate this register';
  end if;
  if p_idempotency_key is null then raise exception 'Idempotency key required'; end if;
  if p_items is null or jsonb_typeof(p_items) is distinct from 'array' then
    raise exception 'Sale items must be a JSON array';
  end if;
  if jsonb_array_length(p_items) not between 1 and 100 then
    raise exception 'Sale must contain between 1 and 100 distinct items';
  end if;
  if p_payment_method is null or p_payment_method not in ('cash','card','wallet','gift_card','other') then
    raise exception 'Unsupported payment method';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_items) as lines(value)
    group by value->>'product_id' having count(*) > 1
  ) then raise exception 'Duplicate product lines are not allowed'; end if;

  perform pg_advisory_xact_lock(hashtextextended(p_organization_id::text||':'||p_idempotency_key::text,0));
  select * into v_existing from public.pos_sales
    where organization_id=p_organization_id and idempotency_key=p_idempotency_key;
  if found then
    if v_existing.cashier_user_id <> v_user and not public.pos_has_role(p_organization_id,array['owner','admin','manager']) then
      raise exception 'Idempotency key belongs to another cashier';
    end if;
    return jsonb_build_object('sale_id',v_existing.id,'receipt_number',v_existing.receipt_number,'status',v_existing.status,'replayed',true);
  end if;

  select o.base_currency into v_currency
    from public.pos_organizations o where o.id=p_organization_id;
  if v_currency is null then raise exception 'Organization not found'; end if;
  if not exists(select 1 from public.pos_locations l where l.id=p_location_id and l.organization_id=p_organization_id and l.active) then
    raise exception 'Active location not found';
  end if;
  if not exists(select 1 from public.pos_registers r where r.id=p_register_id and r.organization_id=p_organization_id and r.location_id=p_location_id and r.active) then
    raise exception 'Active register not found for this location';
  end if;
  if p_customer_id is not null and not exists(select 1 from public.pos_customers c where c.id=p_customer_id and c.organization_id=p_organization_id) then
    raise exception 'Customer does not belong to this organization';
  end if;

  -- Lock all tracked inventory rows before committing any sale data.
  for v_item in select value from jsonb_array_elements(p_items) order by value->>'product_id'
  loop
    if coalesce(v_item->>'product_id','') = '' or coalesce(v_item->>'quantity','') = '' then
      raise exception 'Each sale line requires product_id and quantity';
    end if;
    v_qty := (v_item->>'quantity')::numeric;
    if v_qty <= 0 or v_qty > 9999.999 or v_qty*1000 <> trunc(v_qty*1000) then
      raise exception 'Quantity must be positive and use at most three decimal places';
    end if;
    select p.id,p.sku,p.name,p.unit_price_minor,p.currency,p.track_inventory
      into v_product from public.pos_products p
      where p.id=(v_item->>'product_id')::uuid and p.organization_id=p_organization_id and p.active
      for share;
    if not found then raise exception 'Active product not found'; end if;
    if v_product.currency <> v_currency then raise exception 'Product currency does not match organization currency'; end if;
    if v_product.track_inventory then
      select i.id,(i.quantity_on_hand-i.quantity_reserved) into v_inventory_id,v_on_hand
        from public.pos_inventory i
        where i.organization_id=p_organization_id and i.location_id=p_location_id and i.product_id=v_product.id
        for update;
      if not found then raise exception 'Inventory record missing for product %',v_product.sku; end if;
      if v_on_hand < v_qty then raise exception 'Insufficient stock for product %',v_product.sku; end if;
    end if;
    if round(v_product.unit_price_minor*v_qty) > 9000000000000000 then raise exception 'Sale line exceeds supported limit'; end if;
    v_line_total := round(v_product.unit_price_minor*v_qty)::bigint;
    v_subtotal := v_subtotal + v_line_total;
    if v_subtotal > 9000000000000000 then raise exception 'Sale total exceeds supported limit'; end if;
  end loop;

  if v_subtotal <= 0 then raise exception 'Sale total must be greater than zero'; end if;
  v_sale_status := case when p_payment_method='cash' then 'paid' else 'pending_payment' end;
  v_tender_status := case when p_payment_method='cash' then 'captured' else 'pending' end;
  v_receipt := 'TP-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  insert into public.pos_sales(organization_id,location_id,register_id,cashier_user_id,customer_id,receipt_number,status,currency,subtotal_minor,tax_minor,discount_minor,total_minor,idempotency_key)
  values(p_organization_id,p_location_id,p_register_id,v_user,p_customer_id,v_receipt,v_sale_status,v_currency,v_subtotal,0,0,v_subtotal,p_idempotency_key)
  returning id into v_sale_id;

  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_qty := (v_item->>'quantity')::numeric;
    select p.id,p.sku,p.name,p.unit_price_minor,p.track_inventory
      into v_product from public.pos_products p
      where p.id=(v_item->>'product_id')::uuid and p.organization_id=p_organization_id and p.active;
    v_line_total := round(v_product.unit_price_minor*v_qty)::bigint;
    insert into public.pos_sale_items(organization_id,sale_id,product_id,sku_snapshot,name_snapshot,quantity,unit_price_minor,line_total_minor)
      values(p_organization_id,v_sale_id,v_product.id,v_product.sku,v_product.name,v_qty,v_product.unit_price_minor,v_line_total);
    if v_product.track_inventory then
      if p_payment_method='cash' then
        update public.pos_inventory set quantity_on_hand=quantity_on_hand-v_qty,updated_at=now()
          where organization_id=p_organization_id and location_id=p_location_id and product_id=v_product.id
          returning id into v_inventory_id;
        insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,reference_id,note,created_by)
          values(p_organization_id,p_location_id,v_product.id,'sale',-v_qty,v_sale_id,'Cash sale committed',v_user);
      else
        update public.pos_inventory set quantity_reserved=quantity_reserved+v_qty,updated_at=now()
          where organization_id=p_organization_id and location_id=p_location_id and product_id=v_product.id
          returning id into v_inventory_id;
        insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,reference_id,note,created_by)
          values(p_organization_id,p_location_id,v_product.id,'reservation',v_qty,v_sale_id,'Pending electronic payment reservation',v_user);
      end if;
    end if;
  end loop;

  insert into public.pos_tenders(organization_id,sale_id,method,status,amount_minor,currency)
    values(p_organization_id,v_sale_id,p_payment_method,v_tender_status,v_subtotal,v_currency);
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'sale.committed','sale',v_sale_id,jsonb_build_object('receipt_number',v_receipt,'payment_method',p_payment_method,'payment_status',v_tender_status));

  return jsonb_build_object('sale_id',v_sale_id,'receipt_number',v_receipt,'status',v_sale_status,'payment_status',v_tender_status,'total_minor',v_subtotal,'currency',v_currency,'replayed',false);
end;
$$;

revoke all on function public.pos_commit_sale(uuid,uuid,uuid,jsonb,text,uuid,uuid) from public, anon;
grant execute on function public.pos_commit_sale(uuid,uuid,uuid,jsonb,text,uuid,uuid) to authenticated;


-- Backend-only finalization. Call only after an edge function verifies the payment provider's webhook signature.
create or replace function public.pos_finalize_tender(
  p_sale_id uuid,
  p_provider_event_id text,
  p_provider_reference text,
  p_success boolean
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_sale public.pos_sales%rowtype;
  v_tender public.pos_tenders%rowtype;
  v_item record;
  v_existing public.pos_tenders%rowtype;
begin
  if p_sale_id is null or coalesce(trim(p_provider_event_id),'')='' or p_success is null then
    raise exception 'Sale, provider event and outcome are required';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(p_provider_event_id,0));
  select * into v_existing from public.pos_tenders where provider_event_id=p_provider_event_id;
  if found then
    if v_existing.sale_id <> p_sale_id then raise exception 'Provider event already belongs to another sale'; end if;
    return jsonb_build_object('sale_id',v_existing.sale_id,'payment_status',v_existing.status,'replayed',true);
  end if;
  select * into v_sale from public.pos_sales where id=p_sale_id for update;
  if not found then raise exception 'Sale not found'; end if;
  select * into v_tender from public.pos_tenders where sale_id=p_sale_id order by created_at desc limit 1 for update;
  if not found then raise exception 'Tender not found'; end if;
  if v_sale.status <> 'pending_payment' or v_tender.status <> 'pending' then
    raise exception 'Sale is not awaiting payment confirmation';
  end if;

  for v_item in
    select si.product_id,si.quantity,p.track_inventory
      from public.pos_sale_items si
      join public.pos_products p on p.id=si.product_id and p.organization_id=si.organization_id
      where si.organization_id=v_sale.organization_id and si.sale_id=p_sale_id
  loop
    if v_item.track_inventory then
      if p_success then
        update public.pos_inventory
          set quantity_on_hand=quantity_on_hand-v_item.quantity,
              quantity_reserved=quantity_reserved-v_item.quantity,
              updated_at=now()
          where organization_id=v_sale.organization_id and location_id=v_sale.location_id and product_id=v_item.product_id
            and quantity_reserved >= v_item.quantity and quantity_on_hand >= v_item.quantity;
        if not found then raise exception 'Reserved inventory could not be finalized'; end if;
        insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,reference_id,note,created_by)
          values(v_sale.organization_id,v_sale.location_id,v_item.product_id,'sale',-v_item.quantity,p_sale_id,'Electronic payment captured',v_sale.cashier_user_id);
      else
        update public.pos_inventory
          set quantity_reserved=quantity_reserved-v_item.quantity,updated_at=now()
          where organization_id=v_sale.organization_id and location_id=v_sale.location_id and product_id=v_item.product_id
            and quantity_reserved >= v_item.quantity;
        if not found then raise exception 'Reserved inventory could not be released'; end if;
        insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,reference_id,note,created_by)
          values(v_sale.organization_id,v_sale.location_id,v_item.product_id,'reservation_release',-v_item.quantity,p_sale_id,'Electronic payment failed; reservation released',v_sale.cashier_user_id);
      end if;
    end if;
  end loop;

  update public.pos_tenders set status=case when p_success then 'captured' else 'failed' end,
    provider_reference=p_provider_reference,provider_event_id=p_provider_event_id
    where id=v_tender.id;
  update public.pos_sales set status=case when p_success then 'paid' else 'voided' end where id=p_sale_id;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(v_sale.organization_id,null,case when p_success then 'payment.captured' else 'payment.failed' end,'sale',p_sale_id,
      jsonb_build_object('provider_event_id',p_provider_event_id,'provider_reference',p_provider_reference));
  return jsonb_build_object('sale_id',p_sale_id,'status',case when p_success then 'paid' else 'voided' end,
    'payment_status',case when p_success then 'captured' else 'failed' end,'replayed',false);
end;
$$;

revoke all on function public.pos_finalize_tender(uuid,text,text,boolean) from public, anon, authenticated;
grant execute on function public.pos_finalize_tender(uuid,text,text,boolean) to service_role;
