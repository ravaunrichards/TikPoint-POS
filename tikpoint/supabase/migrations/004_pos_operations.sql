-- Operational data structures and trusted catalog/stock operations.
create table if not exists public.pos_suppliers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 160),
  contact_name text,
  email text,
  phone text,
  tax_reference text,
  notes text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,name)
);
create table if not exists public.pos_purchase_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  location_id uuid not null,
  supplier_id uuid not null,
  order_number text not null,
  status text not null default 'draft' check (status in ('draft','submitted','partially_received','received','cancelled')),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  total_minor bigint not null default 0 check (total_minor >= 0),
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,order_number),
  foreign key (organization_id,location_id) references public.pos_locations(organization_id,id),
  foreign key (organization_id,supplier_id) references public.pos_suppliers(organization_id,id)
);
create table if not exists public.pos_purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  purchase_order_id uuid not null,
  product_id uuid not null,
  quantity_ordered numeric(14,3) not null check (quantity_ordered > 0),
  quantity_received numeric(14,3) not null default 0 check (quantity_received >= 0 and quantity_received <= quantity_ordered),
  unit_cost_minor bigint not null check (unit_cost_minor >= 0),
  line_total_minor bigint not null check (line_total_minor >= 0),
  foreign key (organization_id,purchase_order_id) references public.pos_purchase_orders(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.pos_products(organization_id,id)
);
create table if not exists public.pos_register_shifts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  location_id uuid not null,
  register_id uuid not null,
  opened_by uuid not null references auth.users(id),
  closed_by uuid references auth.users(id),
  status text not null default 'open' check (status in ('open','closed')),
  opening_float_minor bigint not null default 0 check (opening_float_minor >= 0),
  expected_cash_minor bigint,
  counted_cash_minor bigint,
  difference_minor bigint,
  opened_at timestamptz not null default now(),
  closed_at timestamptz,
  foreign key (organization_id,location_id) references public.pos_locations(organization_id,id),
  foreign key (organization_id,register_id) references public.pos_registers(organization_id,id),
  unique (organization_id,id)
);
create unique index if not exists pos_one_open_shift_per_register
  on public.pos_register_shifts(register_id) where status='open';
create table if not exists public.pos_cash_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  shift_id uuid not null,
  movement_type text not null check (movement_type in ('cash_in','cash_out')),
  amount_minor bigint not null check (amount_minor > 0),
  reason text not null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (organization_id,shift_id) references public.pos_register_shifts(organization_id,id)
);
create table if not exists public.pos_returns (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  sale_id uuid not null,
  receipt_number text not null,
  status text not null default 'pending' check (status in ('pending','processed','rejected')),
  reason text not null,
  refund_total_minor bigint not null default 0 check (refund_total_minor >= 0),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (organization_id,sale_id) references public.pos_sales(organization_id,id),
  unique (organization_id,id)
);
create table if not exists public.pos_return_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  return_id uuid not null,
  sale_item_id uuid not null references public.pos_sale_items(id),
  quantity numeric(14,3) not null check (quantity > 0),
  refund_line_minor bigint not null check (refund_line_minor >= 0),
  restock boolean not null default true,
  foreign key (organization_id,return_id) references public.pos_returns(organization_id,id) on delete cascade
);
create table if not exists public.pos_refunds (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  return_id uuid not null,
  method text not null check (method in ('cash','card','wallet','other')),
  status text not null default 'pending' check (status in ('pending','processed','failed')),
  amount_minor bigint not null check (amount_minor > 0),
  provider_reference text,
  created_at timestamptz not null default now(),
  foreign key (organization_id,return_id) references public.pos_returns(organization_id,id) on delete cascade
);

do $$
declare t text;
begin
  foreach t in array array['pos_suppliers','pos_purchase_orders','pos_purchase_order_items','pos_register_shifts','pos_cash_movements','pos_returns','pos_return_items','pos_refunds'] loop
    execute format('alter table public.%I enable row level security',t);
  end loop;
end $$;

drop policy if exists pos_suppliers_read on public.pos_suppliers;
create policy pos_suppliers_read on public.pos_suppliers for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_suppliers_manage on public.pos_suppliers;
create policy pos_suppliers_manage on public.pos_suppliers for all to authenticated using (public.pos_has_role(organization_id,array['owner','admin','manager','inventory'])) with check (public.pos_has_role(organization_id,array['owner','admin','manager','inventory']));
drop policy if exists pos_purchase_orders_read on public.pos_purchase_orders;
create policy pos_purchase_orders_read on public.pos_purchase_orders for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_purchase_items_read on public.pos_purchase_order_items;
create policy pos_purchase_items_read on public.pos_purchase_order_items for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_shifts_read on public.pos_register_shifts;
create policy pos_shifts_read on public.pos_register_shifts for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_cash_movements_read on public.pos_cash_movements;
create policy pos_cash_movements_read on public.pos_cash_movements for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_returns_read on public.pos_returns;
create policy pos_returns_read on public.pos_returns for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_return_items_read on public.pos_return_items;
create policy pos_return_items_read on public.pos_return_items for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_refunds_read on public.pos_refunds;
create policy pos_refunds_read on public.pos_refunds for select to authenticated using (public.pos_is_member(organization_id));

revoke all on public.pos_suppliers,public.pos_purchase_orders,public.pos_purchase_order_items,public.pos_register_shifts,public.pos_cash_movements,public.pos_returns,public.pos_return_items,public.pos_refunds from anon;
grant select on public.pos_suppliers,public.pos_purchase_orders,public.pos_purchase_order_items,public.pos_register_shifts,public.pos_cash_movements,public.pos_returns,public.pos_return_items,public.pos_refunds to authenticated;
grant insert,update,delete on public.pos_suppliers to authenticated;

create or replace function public.pos_create_product(
  p_organization_id uuid,
  p_location_id uuid,
  p_sku text,
  p_barcode text,
  p_name text,
  p_category text,
  p_unit_price_minor bigint,
  p_currency text,
  p_initial_quantity numeric default 0
)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public
as $$
declare v_user uuid:=auth.uid(); v_product uuid; v_currency text; v_qty numeric(14,3):=coalesce(p_initial_quantity,0);
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','inventory']) then raise exception 'Not authorized to create products'; end if;
  if length(trim(coalesce(p_sku,''))) not between 1 and 80 or length(trim(coalesce(p_name,''))) not between 1 and 180 then raise exception 'SKU and product name are required'; end if;
  if p_unit_price_minor is null or p_unit_price_minor < 0 then raise exception 'Price must be zero or greater'; end if;
  if v_qty < 0 or v_qty > 9999999 or v_qty*1000 <> trunc(v_qty*1000) then raise exception 'Initial stock quantity is invalid'; end if;
  select base_currency into v_currency from public.pos_organizations where id=p_organization_id;
  if v_currency is null or p_currency <> v_currency then raise exception 'Product currency must match organization currency'; end if;
  if not exists(select 1 from public.pos_locations where id=p_location_id and organization_id=p_organization_id and active) then raise exception 'Active location not found'; end if;
  insert into public.pos_products(organization_id,sku,barcode,name,category,unit_price_minor,currency)
    values(p_organization_id,trim(p_sku),nullif(trim(coalesce(p_barcode,'')),''),trim(p_name),nullif(trim(coalesce(p_category,'')),''),p_unit_price_minor,p_currency)
    returning id into v_product;
  insert into public.pos_inventory(organization_id,location_id,product_id,quantity_on_hand)
    values(p_organization_id,p_location_id,v_product,v_qty);
  if v_qty > 0 then
    insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,note,created_by)
      values(p_organization_id,p_location_id,v_product,'opening',v_qty,'Initial product stock',v_user);
  end if;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'product.created','product',v_product,jsonb_build_object('sku',p_sku,'initial_quantity',v_qty));
  return jsonb_build_object('product_id',v_product,'initial_quantity',v_qty);
end $$;
revoke all on function public.pos_create_product(uuid,uuid,text,text,text,text,bigint,text,numeric) from public,anon;
grant execute on function public.pos_create_product(uuid,uuid,text,text,text,text,bigint,text,numeric) to authenticated;

create or replace function public.pos_adjust_inventory(
  p_organization_id uuid,
  p_location_id uuid,
  p_product_id uuid,
  p_quantity_delta numeric,
  p_note text
)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public
as $$
declare v_user uuid:=auth.uid(); v_inventory public.pos_inventory%rowtype; v_new numeric(14,3);
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','inventory']) then raise exception 'Not authorized to adjust inventory'; end if;
  if p_quantity_delta is null or p_quantity_delta=0 or p_quantity_delta*1000<>trunc(p_quantity_delta*1000) then raise exception 'Adjustment must be non-zero with at most three decimal places'; end if;
  if length(trim(coalesce(p_note,''))) not between 3 and 240 then raise exception 'Adjustment reason is required'; end if;
  select * into v_inventory from public.pos_inventory
    where organization_id=p_organization_id and location_id=p_location_id and product_id=p_product_id for update;
  if not found then raise exception 'Inventory record not found'; end if;
  v_new:=v_inventory.quantity_on_hand+p_quantity_delta;
  if v_new < v_inventory.quantity_reserved then raise exception 'Adjustment cannot reduce stock below reserved quantity'; end if;
  update public.pos_inventory set quantity_on_hand=v_new,updated_at=now() where id=v_inventory.id;
  insert into public.pos_stock_movements(organization_id,location_id,product_id,movement_type,quantity_delta,note,created_by)
    values(p_organization_id,p_location_id,p_product_id,'adjustment',p_quantity_delta,trim(p_note),v_user);
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'inventory.adjusted','product',p_product_id,jsonb_build_object('quantity_delta',p_quantity_delta,'note',trim(p_note)));
  return jsonb_build_object('product_id',p_product_id,'quantity_on_hand',v_new,'quantity_reserved',v_inventory.quantity_reserved);
end $$;
revoke all on function public.pos_adjust_inventory(uuid,uuid,uuid,numeric,text) from public,anon;
grant execute on function public.pos_adjust_inventory(uuid,uuid,uuid,numeric,text) to authenticated;


-- Register shifts connect a cash drawer's opening float, paid cash sales and cash movements.
alter table public.pos_sales add column if not exists shift_id uuid;
do $$
begin
  if not exists(select 1 from pg_constraint where conname='pos_sales_shift_fk') then
    alter table public.pos_sales add constraint pos_sales_shift_fk
      foreign key (organization_id,shift_id) references public.pos_register_shifts(organization_id,id);
  end if;
end $$;

create or replace function public.pos_assign_open_shift()
returns trigger language plpgsql security definer
set search_path = pg_catalog, public
as $$
declare v_shift uuid;
begin
  select id into v_shift from public.pos_register_shifts
    where organization_id=new.organization_id and location_id=new.location_id
      and register_id=new.register_id and status='open'
    for update;
  if not found then raise exception 'Open a register shift before recording a sale'; end if;
  new.shift_id:=v_shift;
  return new;
end $$;
drop trigger if exists pos_sales_require_open_shift on public.pos_sales;
create trigger pos_sales_require_open_shift before insert on public.pos_sales
for each row execute function public.pos_assign_open_shift();
revoke all on function public.pos_assign_open_shift() from public,anon,authenticated;

create or replace function public.pos_open_register_shift(
  p_organization_id uuid,
  p_location_id uuid,
  p_register_id uuid,
  p_opening_float_minor bigint default 0
)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public
as $$
declare v_user uuid:=auth.uid(); v_shift uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','cashier']) then raise exception 'Not authorized to open this register'; end if;
  if coalesce(p_opening_float_minor,0)<0 then raise exception 'Opening float cannot be negative'; end if;
  if not exists(select 1 from public.pos_registers where id=p_register_id and organization_id=p_organization_id and location_id=p_location_id and active) then
    raise exception 'Active register not found';
  end if;
  if exists(select 1 from public.pos_register_shifts where register_id=p_register_id and status='open') then
    raise exception 'Register already has an open shift';
  end if;
  insert into public.pos_register_shifts(organization_id,location_id,register_id,opened_by,opening_float_minor)
    values(p_organization_id,p_location_id,p_register_id,v_user,coalesce(p_opening_float_minor,0))
    returning id into v_shift;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'register.shift_opened','register_shift',v_shift,jsonb_build_object('opening_float_minor',p_opening_float_minor));
  return jsonb_build_object('shift_id',v_shift,'status','open');
end $$;
revoke all on function public.pos_open_register_shift(uuid,uuid,uuid,bigint) from public,anon;
grant execute on function public.pos_open_register_shift(uuid,uuid,uuid,bigint) to authenticated;

create or replace function public.pos_record_cash_movement(
  p_shift_id uuid,
  p_movement_type text,
  p_amount_minor bigint,
  p_reason text
)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public
as $$
declare v_user uuid:=auth.uid(); v_shift public.pos_register_shifts%rowtype; v_movement uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_movement_type not in ('cash_in','cash_out') or coalesce(p_amount_minor,0)<=0 then raise exception 'Valid cash movement and amount are required'; end if;
  if length(trim(coalesce(p_reason,''))) not between 3 and 180 then raise exception 'Cash movement reason is required'; end if;
  select * into v_shift from public.pos_register_shifts where id=p_shift_id for update;
  if not found or v_shift.status<>'open' then raise exception 'Open register shift not found'; end if;
  if not public.pos_has_role(v_shift.organization_id,array['owner','admin','manager','cashier']) then raise exception 'Not authorized to record cash movement'; end if;
  insert into public.pos_cash_movements(organization_id,shift_id,movement_type,amount_minor,reason,created_by)
    values(v_shift.organization_id,p_shift_id,p_movement_type,p_amount_minor,trim(p_reason),v_user)
    returning id into v_movement;
  return jsonb_build_object('movement_id',v_movement,'status','recorded');
end $$;
revoke all on function public.pos_record_cash_movement(uuid,text,bigint,text) from public,anon;
grant execute on function public.pos_record_cash_movement(uuid,text,bigint,text) to authenticated;

create or replace function public.pos_close_register_shift(
  p_shift_id uuid,
  p_counted_cash_minor bigint
)
returns jsonb language plpgsql security definer
set search_path = pg_catalog, public
as $$
declare
  v_user uuid:=auth.uid();
  v_shift public.pos_register_shifts%rowtype;
  v_expected bigint;
  v_difference bigint;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if coalesce(p_counted_cash_minor,-1)<0 then raise exception 'Counted cash cannot be negative'; end if;
  select * into v_shift from public.pos_register_shifts where id=p_shift_id for update;
  if not found or v_shift.status<>'open' then raise exception 'Open register shift not found'; end if;
  if not public.pos_has_role(v_shift.organization_id,array['owner','admin','manager','cashier']) then raise exception 'Not authorized to close this register'; end if;
  if v_shift.opened_by<>v_user and not public.pos_has_role(v_shift.organization_id,array['owner','admin','manager']) then
    raise exception 'Cashiers may only close their own shifts';
  end if;
  select v_shift.opening_float_minor
    +coalesce((select sum(t.amount_minor) from public.pos_tenders t join public.pos_sales s on s.id=t.sale_id and s.organization_id=t.organization_id
      where s.shift_id=p_shift_id and t.method='cash' and t.status='captured'),0)
    +coalesce((select sum(case when movement_type='cash_in' then amount_minor else -amount_minor end)
      from public.pos_cash_movements where shift_id=p_shift_id),0)
    into v_expected;
  v_difference:=p_counted_cash_minor-v_expected;
  update public.pos_register_shifts set status='closed',closed_by=v_user,expected_cash_minor=v_expected,
    counted_cash_minor=p_counted_cash_minor,difference_minor=v_difference,closed_at=now()
    where id=p_shift_id;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(v_shift.organization_id,v_user,'register.shift_closed','register_shift',p_shift_id,
      jsonb_build_object('expected_cash_minor',v_expected,'counted_cash_minor',p_counted_cash_minor,'difference_minor',v_difference));
  return jsonb_build_object('shift_id',p_shift_id,'status','closed','expected_cash_minor',v_expected,
    'counted_cash_minor',p_counted_cash_minor,'difference_minor',v_difference);
end $$;
revoke all on function public.pos_close_register_shift(uuid,bigint) from public,anon;
grant execute on function public.pos_close_register_shift(uuid,bigint) to authenticated;
