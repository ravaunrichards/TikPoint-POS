-- Per-product tax exemptions and rate overrides, snapshotted at sale and invoice time.
alter table public.pos_products
  add column if not exists tax_exempt boolean not null default false,
  add column if not exists tax_rate_bps_override integer null check (tax_rate_bps_override between 0 and 10000);
alter table public.pos_sale_items
  add column if not exists tax_rate_bps_snapshot integer not null default 0 check (tax_rate_bps_snapshot between 0 and 10000),
  add column if not exists tax_mode_snapshot text not null default 'exclusive' check (tax_mode_snapshot in ('exclusive','inclusive')),
  add column if not exists tax_label_snapshot text not null default 'Tax',
  add column if not exists tax_exempt_snapshot boolean not null default false;
alter table public.pos_invoice_items
  add column if not exists tax_rate_bps_snapshot integer not null default 0 check (tax_rate_bps_snapshot between 0 and 10000),
  add column if not exists tax_mode_snapshot text not null default 'exclusive' check (tax_mode_snapshot in ('exclusive','inclusive')),
  add column if not exists tax_label_snapshot text not null default 'Tax',
  add column if not exists tax_exempt_snapshot boolean not null default false;

create or replace function public.pos_create_product_with_tax(
  p_organization_id uuid,p_location_id uuid,p_sku text,p_barcode text,p_name text,p_category text,
  p_unit_price_minor bigint,p_currency text,p_initial_quantity numeric default 0,
  p_tax_exempt boolean default false,p_tax_rate_bps_override integer default null
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_result jsonb; v_product_id uuid;
begin
  if p_tax_exempt is null or (p_tax_rate_bps_override is not null and p_tax_rate_bps_override not between 0 and 10000) then
    raise exception 'Invalid product tax configuration';
  end if;
  v_result:=public.pos_create_product(p_organization_id,p_location_id,p_sku,p_barcode,p_name,p_category,p_unit_price_minor,p_currency,p_initial_quantity);
  v_product_id:=(v_result->>'product_id')::uuid;
  update public.pos_products set tax_exempt=p_tax_exempt,tax_rate_bps_override=case when p_tax_exempt then null else p_tax_rate_bps_override end
    where id=v_product_id and organization_id=p_organization_id;
  return v_result||jsonb_build_object('tax_exempt',p_tax_exempt,'tax_rate_bps_override',case when p_tax_exempt then null else p_tax_rate_bps_override end);
end
$function$;
revoke all on function public.pos_create_product_with_tax(uuid,uuid,text,text,text,text,bigint,text,numeric,boolean,integer) from public,anon;
grant execute on function public.pos_create_product_with_tax(uuid,uuid,text,text,text,text,bigint,text,numeric,boolean,integer) to authenticated;

create or replace function public.pos_commit_sale_with_tax(
  p_organization_id uuid,p_location_id uuid,p_register_id uuid,p_items jsonb,
  p_payment_method text,p_idempotency_key uuid,p_customer_id uuid default null
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare
  v_result jsonb; v_sale_id uuid; v_settings public.pos_tax_settings%rowtype;
  v_sale public.pos_sales%rowtype; v_item record; v_line_tax bigint; v_tax_total bigint:=0;
  v_total bigint; v_rate integer:=0; v_line_rate integer:=0; v_enabled boolean:=false; v_mode text:='exclusive'; v_label text:='Tax';
begin
  select * into v_settings from public.pos_tax_settings where organization_id=p_organization_id;
  if found and v_settings.enabled then
    v_enabled:=true; v_rate:=v_settings.rate_bps; v_mode:=v_settings.price_mode; v_label:=v_settings.tax_label;
  end if;
  v_result:=public.pos_commit_sale(p_organization_id,p_location_id,p_register_id,p_items,p_payment_method,p_idempotency_key,p_customer_id);
  if coalesce((v_result->>'replayed')::boolean,false) then return v_result; end if;
  v_sale_id:=(v_result->>'sale_id')::uuid;
  select * into v_sale from public.pos_sales where id=v_sale_id and organization_id=p_organization_id for update;
  if not found then raise exception 'Committed sale could not be loaded'; end if;

  for v_item in
    select si.id,si.product_id,si.line_total_minor,p.tax_exempt,p.tax_rate_bps_override
    from public.pos_sale_items si
    join public.pos_products p on p.id=si.product_id and p.organization_id=si.organization_id
    where si.organization_id=p_organization_id and si.sale_id=v_sale_id
    order by si.id for update of si
  loop
    v_line_rate:=case when not v_enabled or v_item.tax_exempt then 0 else coalesce(v_item.tax_rate_bps_override,v_rate) end;
    if v_line_rate=0 then v_line_tax:=0;
    elsif v_mode='inclusive' then v_line_tax:=round(v_item.line_total_minor::numeric*v_line_rate/(10000+v_line_rate))::bigint;
    else v_line_tax:=round(v_item.line_total_minor::numeric*v_line_rate/10000)::bigint;
    end if;
    update public.pos_sale_items set tax_minor=v_line_tax,tax_rate_bps_snapshot=v_line_rate,
      tax_mode_snapshot=v_mode,tax_label_snapshot=case when v_item.tax_exempt then 'Exempt' else v_label end,
      tax_exempt_snapshot=v_item.tax_exempt where id=v_item.id;
    v_tax_total:=v_tax_total+v_line_tax;
  end loop;
  v_total:=case when v_mode='inclusive' then v_sale.subtotal_minor else v_sale.subtotal_minor+v_tax_total end;
  if v_total>9000000000000000 then raise exception 'Tax-inclusive sale total exceeds supported limit'; end if;
  update public.pos_sales set tax_minor=v_tax_total,total_minor=v_total,tax_rate_bps=v_rate,tax_mode=v_mode,tax_label=v_label
    where id=v_sale_id;
  update public.pos_tenders set amount_minor=v_total where sale_id=v_sale_id and status in ('captured','pending');
  update public.pos_audit_events set metadata=metadata||jsonb_build_object('subtotal_minor',v_sale.subtotal_minor,'tax_minor',v_tax_total,'total_minor',v_total,'tax_rate_bps',v_rate,'tax_mode',v_mode,'tax_label',v_label)
    where organization_id=p_organization_id and entity_type='sale' and entity_id=v_sale_id and event_type='sale.committed';
  return v_result||jsonb_build_object('subtotal_minor',v_sale.subtotal_minor,'tax_minor',v_tax_total,'total_minor',v_total,'tax_rate_bps',v_rate,'tax_mode',v_mode,'tax_label',v_label);
end
$function$;
revoke all on function public.pos_commit_sale_with_tax(uuid,uuid,uuid,jsonb,text,uuid,uuid) from public,anon;
grant execute on function public.pos_commit_sale_with_tax(uuid,uuid,uuid,jsonb,text,uuid,uuid) to authenticated;

create or replace function public.pos_snapshot_invoice_item_tax()
returns trigger language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_sale_id uuid;
begin
  select i.sale_id into v_sale_id from public.pos_invoices i
    where i.organization_id=new.organization_id and i.id=new.invoice_id;
  select si.tax_minor,si.tax_rate_bps_snapshot,si.tax_mode_snapshot,si.tax_label_snapshot,si.tax_exempt_snapshot
    into new.tax_minor,new.tax_rate_bps_snapshot,new.tax_mode_snapshot,new.tax_label_snapshot,new.tax_exempt_snapshot
  from public.pos_sale_items si
  where si.organization_id=new.organization_id and si.sale_id=v_sale_id
    and si.sku_snapshot=new.sku_snapshot and si.name_snapshot=new.name_snapshot
    and si.quantity=new.quantity and si.unit_price_minor=new.unit_price_minor;
  return new;
end
$function$;
revoke all on function public.pos_snapshot_invoice_item_tax() from public,anon,authenticated;
