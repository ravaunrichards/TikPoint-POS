-- Supplier purchasing, partial receiving, returns and refund reconciliation.
alter table public.pos_refunds add column if not exists provider_event_id text;
create unique index if not exists pos_refunds_provider_event_unique
  on public.pos_refunds(provider_event_id) where provider_event_id is not null;

create or replace function public.pos_create_supplier(
  p_organization_id uuid,p_name text,p_contact_name text default null,p_email text default null,p_phone text default null,p_tax_reference text default null
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_user uuid:=auth.uid(); v_supplier uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','inventory']) then raise exception 'Not authorized to manage suppliers'; end if;
  if length(trim(coalesce(p_name,''))) not between 1 and 160 then raise exception 'Supplier name is required'; end if;
  insert into public.pos_suppliers(organization_id,name,contact_name,email,phone,tax_reference)
    values(p_organization_id,trim(p_name),nullif(trim(coalesce(p_contact_name,'')),''),nullif(trim(coalesce(p_email,'')),''),nullif(trim(coalesce(p_phone,'')),''),nullif(trim(coalesce(p_tax_reference,'')),''))
    returning id into v_supplier;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id)
    values(p_organization_id,v_user,'supplier.created','supplier',v_supplier);
  return jsonb_build_object('supplier_id',v_supplier);
end
$function$;
revoke all on function public.pos_create_supplier(uuid,text,text,text,text,text) from public,anon;
grant execute on function public.pos_create_supplier(uuid,text,text,text,text,text) to authenticated;

create or replace function public.pos_create_purchase_order(
  p_organization_id uuid,p_location_id uuid,p_supplier_id uuid,p_currency text,p_items jsonb
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare
  v_user uuid:=auth.uid(); v_currency text; v_item jsonb; v_product record;
  v_po uuid; v_order_number text; v_qty numeric(14,3); v_cost bigint; v_line bigint; v_total bigint:=0;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','inventory']) then raise exception 'Not authorized to create purchase orders'; end if;
  if p_items is null or jsonb_typeof(p_items) is distinct from 'array' then raise exception 'Purchase order lines must be a JSON array'; end if;
  if jsonb_array_length(p_items) not between 1 and 100 then raise exception 'Purchase order must contain 1 to 100 lines'; end if;
  if exists(select 1 from jsonb_array_elements(p_items) as lines(value) group by value->>'product_id' having count(*)>1) then raise exception 'Duplicate purchase order product lines are not allowed'; end if;
  select base_currency into v_currency from public.pos_organizations where id=p_organization_id;
  if v_currency is null or p_currency is distinct from v_currency then raise exception 'Purchase order currency must match organization currency'; end if;
  if not exists(select 1 from public.pos_locations where id=p_location_id and organization_id=p_organization_id and active) then raise exception 'Active location not found'; end if;
  if not exists(select 1 from public.pos_suppliers where id=p_supplier_id and organization_id=p_organization_id and active) then raise exception 'Active supplier not found'; end if;
  v_order_number:='PO-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  insert into public.pos_purchase_orders(organization_id,location_id,supplier_id,order_number,status,currency,created_by)
    values(p_organization_id,p_location_id,p_supplier_id,v_order_number,'submitted',v_currency,v_user) returning id into v_po;
  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_qty:=(v_item->>'quantity')::numeric;
    v_cost:=(v_item->>'unit_cost_minor')::bigint;
    if v_qty<=0 or v_qty>9999999 or v_qty*1000<>trunc(v_qty*1000) or v_cost<0 then raise exception 'Invalid purchase order quantity or unit cost'; end if;
    select p.id,p.sku,p.track_inventory into v_product from public.pos_products p
      where p.id=(v_item->>'product_id')::uuid and p.organization_id=p_organization_id and p.active;
    if not found or not v_product.track_inventory then raise exception 'Active inventory-tracked product not found'; end if;
    if round(v_cost*v_qty)>9000000000000000 then raise exception 'Purchase order line exceeds supported limit'; end if;
    v_line:=round(v_cost*v_qty)::bigint; v_total:=v_total+v_line;
    if v_total>9000000000000000 then raise exception 'Purchase order total exceeds supported limit'; end if;
    insert into public.pos_purchase_order_items(organization_id,purchase_order_id,product_id,quantity_ordered,unit_cost_minor,line_total_minor)
      values(p_organization_id,v_po,v_product.id,v_qty,v_cost,v_line);
  end loop;
  update public.pos_purchase_orders set total_minor=v_total where id=v_po;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'purchase_order.created','purchase_order',v_po,jsonb_build_object('order_number',v_order_number,'total_minor',v_total));
  return jsonb_build_object('purchase_order_id',v_po,'order_number',v_order_number,'total_minor',v_total);
end
$function$;
revoke all on function public.pos_create_purchase_order(uuid,uuid,uuid,text,jsonb) from public,anon;
grant execute on function public.pos_create_purchase_order(uuid,uuid,uuid,text,jsonb) to authenticated;

create or replace function public.pos_receive_purchase_order(p_organization_id uuid,p_purchase_order_id uuid,p_receipts jsonb)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare
  v_user uuid:=auth.uid(); v_po public.pos_purchase_orders%rowtype; v_item jsonb;
  v_line public.pos_purchase_order_items%rowtype; v_qty numeric(14,3); v_remaining boolean; v_received integer:=0;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','inventory']) then raise exception 'Not authorized to receive purchase orders'; end if;
  if p_receipts is null or jsonb_typeof(p_receipts) is distinct from 'array' then raise exception 'Receipt lines must be a JSON array'; end if;
  if jsonb_array_length(p_receipts) not between 1 and 100 then raise exception 'Receipt must contain 1 to 100 lines'; end if;
  if exists(select 1 from jsonb_array_elements(p_receipts) as lines(value) group by value->>'purchase_order_item_id' having count(*)>1) then raise exception 'Duplicate receipt lines are not allowed'; end if;
  select * into v_po from public.pos_purchase_orders where id=p_purchase_order_id and organization_id=p_organization_id for update;
  if not found or v_po.status not in ('submitted','partially_received') then raise exception 'Purchase order is not open for receiving'; end if;
  for v_item in select value from jsonb_array_elements(p_receipts)
  loop
    v_qty:=(v_item->>'quantity')::numeric;
    if v_qty<=0 or v_qty*1000<>trunc(v_qty*1000) then raise exception 'Received quantity must be positive'; end if;
    select * into v_line from public.pos_purchase_order_items
      where id=(v_item->>'purchase_order_item_id')::uuid and organization_id=p_organization_id and purchase_order_id=p_purchase_order_id for update;
    if not found then raise exception 'Purchase order line not found'; end if;
    if v_line.quantity_received+v_qty>v_line.quantity_ordered then raise exception 'Received quantity exceeds outstanding order quantity'; end if;
    update public.pos_purchase_order_items set quantity_received=quantity_received+v_qty where id=v_line.id;
    insert into public.pos_inventory as inv(organization_id,location_id,product_id,quantity_on_hand)
      values(p_organization_id,v_po.location_id,v_line.product_id,v_qty)
      on conflict(location_id,product_id) do update set quantity_on_hand=inv.quantity_on_hand+excluded.quantity_on_hand,updated_at=now();
    insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,reference_id,note,created_by)
      values(p_organization_id,v_po.location_id,v_line.product_id,'purchase',v_qty,p_purchase_order_id,'Purchase order receiving',v_user);
    v_received:=v_received+1;
  end loop;
  select exists(select 1 from public.pos_purchase_order_items where purchase_order_id=p_purchase_order_id and quantity_received<quantity_ordered) into v_remaining;
  update public.pos_purchase_orders set status=case when v_remaining then 'partially_received' else 'received' end,updated_at=now() where id=p_purchase_order_id;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'purchase_order.received','purchase_order',p_purchase_order_id,jsonb_build_object('lines_received',v_received));
  return jsonb_build_object('purchase_order_id',p_purchase_order_id,'status',case when v_remaining then 'partially_received' else 'received' end,'lines_received',v_received);
end
$function$;
revoke all on function public.pos_receive_purchase_order(uuid,uuid,jsonb) from public,anon;
grant execute on function public.pos_receive_purchase_order(uuid,uuid,jsonb) to authenticated;

create or replace function public.pos_process_return(
  p_organization_id uuid,p_sale_id uuid,p_reason text,p_method text,p_items jsonb
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare
  v_user uuid:=auth.uid(); v_sale public.pos_sales%rowtype; v_return uuid; v_item jsonb;
  v_line record; v_qty numeric(14,3); v_returned numeric(14,3); v_refund_line bigint; v_total bigint:=0;
  v_restock boolean;
  v_cash_shift_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','cashier']) then raise exception 'Not authorized to process returns'; end if;
  if length(trim(coalesce(p_reason,''))) not between 3 and 240 then raise exception 'Return reason is required'; end if;
  if p_method is null or p_method not in ('cash','card','wallet','other') then raise exception 'Invalid refund method'; end if;
  if p_items is null or jsonb_typeof(p_items) is distinct from 'array' then raise exception 'Return lines must be a JSON array'; end if;
  if jsonb_array_length(p_items) not between 1 and 100 then raise exception 'Return must contain 1 to 100 lines'; end if;
  if exists(select 1 from jsonb_array_elements(p_items) as lines(value) group by value->>'sale_item_id' having count(*)>1) then raise exception 'Duplicate return lines are not allowed'; end if;
  select * into v_sale from public.pos_sales where id=p_sale_id and organization_id=p_organization_id for update;
  if not found or v_sale.status not in ('paid','refunded') then raise exception 'Only paid sales can be returned'; end if;
  insert into public.pos_returns(organization_id,sale_id,receipt_number,status,reason,created_by)
    values(p_organization_id,p_sale_id,v_sale.receipt_number,'processed',trim(p_reason),v_user) returning id into v_return;
  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_qty:=(v_item->>'quantity')::numeric;
    v_restock:=coalesce((v_item->>'restock')::boolean,true);
    if v_qty<=0 or v_qty*1000<>trunc(v_qty*1000) then raise exception 'Return quantity must be positive'; end if;
    select si.id,si.product_id,si.quantity,si.unit_price_minor,p.track_inventory
      into v_line from public.pos_sale_items si
      join public.pos_products p on p.id=si.product_id and p.organization_id=si.organization_id
      where si.id=(v_item->>'sale_item_id')::uuid and si.organization_id=p_organization_id and si.sale_id=p_sale_id
      for update of si;
    if not found then raise exception 'Sale item not found'; end if;
    select coalesce(sum(ri.quantity),0) into v_returned
      from public.pos_return_items ri join public.pos_returns r on r.id=ri.return_id and r.organization_id=ri.organization_id
      where ri.sale_item_id=v_line.id and r.status='processed';
    if v_returned+v_qty>v_line.quantity then raise exception 'Return quantity exceeds the unreturned quantity'; end if;
    v_refund_line:=round(v_line.unit_price_minor*v_qty)::bigint; v_total:=v_total+v_refund_line;
    insert into public.pos_return_items(organization_id,return_id,sale_item_id,quantity,refund_line_minor,restock)
      values(p_organization_id,v_return,v_line.id,v_qty,v_refund_line,v_restock);
    if v_restock and v_line.track_inventory then
      update public.pos_inventory set quantity_on_hand=quantity_on_hand+v_qty,updated_at=now()
        where organization_id=p_organization_id and location_id=v_sale.location_id and product_id=v_line.product_id;
      if not found then raise exception 'Inventory record missing for returned product'; end if;
      insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,reference_id,note,created_by)
        values(p_organization_id,v_sale.location_id,v_line.product_id,'return',v_qty,v_return,'Customer return restock',v_user);
    end if;
  end loop;
  if p_method='cash' and v_total>0 then
    select id into v_cash_shift_id from public.pos_register_shifts
      where organization_id=p_organization_id and register_id=v_sale.register_id and status='open'
      for update;
    if not found then raise exception 'Open register shift required to issue a cash refund'; end if;
  end if;
  update public.pos_returns set refund_total_minor=v_total where id=v_return;
  if v_total>0 then
    insert into public.pos_refunds(organization_id,return_id,method,status,amount_minor)
      values(p_organization_id,v_return,p_method,case when p_method='cash' then 'processed' else 'pending' end,v_total);
  end if;
  if p_method='cash' and v_total>0 then
    insert into public.pos_cash_movements(organization_id,shift_id,movement_type,amount_minor,reason,created_by)
      values(p_organization_id,v_cash_shift_id,'cash_out',v_total,'Cash refund for return '||v_sale.receipt_number,v_user);
    if (select coalesce(sum(rf.amount_minor),0) from public.pos_refunds rf join public.pos_returns r on r.id=rf.return_id and r.organization_id=rf.organization_id where r.sale_id=p_sale_id and rf.status='processed')>=v_sale.total_minor then
      update public.pos_sales set status='refunded' where id=p_sale_id;
    end if;
  end if;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'sale.returned','return',v_return,jsonb_build_object('sale_id',p_sale_id,'refund_total_minor',v_total,'method',p_method));
  return jsonb_build_object('return_id',v_return,'refund_total_minor',v_total,'refund_status',case when p_method='cash' then 'processed' else 'pending' end);
end
$function$;
revoke all on function public.pos_process_return(uuid,uuid,text,text,jsonb) from public,anon;
grant execute on function public.pos_process_return(uuid,uuid,text,text,jsonb) to authenticated;

create or replace function public.pos_finalize_refund(
  p_refund_id uuid,p_provider_event_id text,p_provider_reference text,p_success boolean
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_refund public.pos_refunds%rowtype; v_return public.pos_returns%rowtype; v_existing public.pos_refunds%rowtype; v_sale_id uuid; v_sale_total bigint; v_processed bigint;
begin
  if p_refund_id is null or coalesce(trim(p_provider_event_id),'')='' or p_success is null then raise exception 'Refund, provider event and outcome are required'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_provider_event_id,0));
  select * into v_existing from public.pos_refunds where provider_event_id=p_provider_event_id;
  if found then
    if v_existing.id<>p_refund_id then raise exception 'Provider event already belongs to another refund'; end if;
    return jsonb_build_object('refund_id',v_existing.id,'status',v_existing.status,'replayed',true);
  end if;
  select * into v_refund from public.pos_refunds where id=p_refund_id for update;
  if not found or v_refund.status<>'pending' then raise exception 'Pending refund not found'; end if;
  select sale_id into v_sale_id from public.pos_returns where id=v_refund.return_id;
  update public.pos_refunds set status=case when p_success then 'processed' else 'failed' end,
    provider_reference=p_provider_reference,provider_event_id=p_provider_event_id where id=p_refund_id;
  if p_success then
    select total_minor into v_sale_total from public.pos_sales where id=v_sale_id;
    select coalesce(sum(rf.amount_minor),0) into v_processed
      from public.pos_refunds rf join public.pos_returns r on r.id=rf.return_id and r.organization_id=rf.organization_id
      where r.sale_id=v_sale_id and rf.status='processed';
    if v_processed>=v_sale_total then update public.pos_sales set status='refunded' where id=v_sale_id; end if;
  end if;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(v_refund.organization_id,null,case when p_success then 'refund.processed' else 'refund.failed' end,'refund',p_refund_id,
      jsonb_build_object('provider_event_id',p_provider_event_id,'provider_reference',p_provider_reference));
  return jsonb_build_object('refund_id',p_refund_id,'status',case when p_success then 'processed' else 'failed' end,'replayed',false);
end
$function$;
revoke all on function public.pos_finalize_refund(uuid,text,text,boolean) from public,anon,authenticated;
grant execute on function public.pos_finalize_refund(uuid,text,text,boolean) to service_role;
