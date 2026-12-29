-- TikPoint POS clean-room core schema.
-- Apply additively to the same Supabase project and main branch used by TIKORA.
create extension if not exists pgcrypto;

create table if not exists public.pos_organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 120),
  base_currency text not null default 'JMD' check (base_currency ~ '^[A-Z]{3}$'),
  created_at timestamptz not null default now()
);

create table if not exists public.pos_memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','admin','manager','cashier','inventory')),
  created_at timestamptz not null default now(),
  unique (organization_id,user_id)
);
create index if not exists pos_memberships_user_idx on public.pos_memberships(user_id,organization_id);

create or replace function public.pos_is_member(p_org uuid)
returns boolean language sql stable security definer
set search_path = pg_catalog, public
as $function$ select exists (select 1 from public.pos_memberships m where m.organization_id=p_org and m.user_id=auth.uid()) $function$;

create or replace function public.pos_has_role(p_org uuid, p_roles text[])
returns boolean language sql stable security definer
set search_path = pg_catalog, public
as $function$ select exists (select 1 from public.pos_memberships m where m.organization_id=p_org and m.user_id=auth.uid() and m.role=any(p_roles)) $function$;
revoke all on function public.pos_is_member(uuid),public.pos_has_role(uuid,text[]) from public,anon;
grant execute on function public.pos_is_member(uuid),public.pos_has_role(uuid,text[]) to authenticated;

create table if not exists public.pos_locations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 100),
  address text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (organization_id,id)
);
create table if not exists public.pos_registers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  location_id uuid not null,
  name text not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  foreign key (organization_id,location_id) references public.pos_locations(organization_id,id) on delete cascade,
  unique (organization_id,id)
);
create table if not exists public.pos_products (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  sku text not null,
  barcode text,
  name text not null check (length(trim(name)) between 1 and 180),
  description text,
  category text,
  unit_price_minor bigint not null check (unit_price_minor >= 0),
  currency text not null default 'JMD' check (currency ~ '^[A-Z]{3}$'),
  track_inventory boolean not null default true,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,sku),
  unique (organization_id,id)
);
create unique index if not exists pos_products_barcode_unique on public.pos_products(organization_id,barcode) where barcode is not null;

create table if not exists public.pos_inventory (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  location_id uuid not null,
  product_id uuid not null,
  quantity_on_hand numeric(14,3) not null default 0 check (quantity_on_hand >= 0),
  reorder_level numeric(14,3) not null default 0 check (reorder_level >= 0),
  updated_at timestamptz not null default now(),
  foreign key (organization_id,location_id) references public.pos_locations(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.pos_products(organization_id,id) on delete cascade,
  unique (location_id,product_id)
);

create table if not exists public.pos_customers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  display_name text not null,
  email text,
  phone text,
  created_at timestamptz not null default now(),
  unique (organization_id,id)
);
create table if not exists public.pos_sales (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  location_id uuid not null,
  register_id uuid not null,
  cashier_user_id uuid not null references auth.users(id),
  customer_id uuid,
  receipt_number text not null,
  status text not null default 'draft' check (status in ('draft','pending_payment','paid','voided','refunded')),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  subtotal_minor bigint not null default 0 check (subtotal_minor >= 0),
  tax_minor bigint not null default 0 check (tax_minor >= 0),
  discount_minor bigint not null default 0 check (discount_minor >= 0),
  total_minor bigint not null default 0 check (total_minor >= 0),
  idempotency_key uuid not null,
  created_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,receipt_number),
  unique (organization_id,idempotency_key),
  foreign key (organization_id,location_id) references public.pos_locations(organization_id,id),
  foreign key (organization_id,register_id) references public.pos_registers(organization_id,id),
  foreign key (organization_id,customer_id) references public.pos_customers(organization_id,id)
);
create table if not exists public.pos_sale_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  sale_id uuid not null,
  product_id uuid,
  sku_snapshot text not null,
  name_snapshot text not null,
  quantity numeric(14,3) not null check (quantity > 0),
  unit_price_minor bigint not null check (unit_price_minor >= 0),
  line_total_minor bigint not null check (line_total_minor >= 0),
  foreign key (organization_id,sale_id) references public.pos_sales(organization_id,id) on delete cascade,
  foreign key (organization_id,product_id) references public.pos_products(organization_id,id)
);
create table if not exists public.pos_tenders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  sale_id uuid not null,
  method text not null check (method in ('cash','card','wallet','gift_card','other')),
  status text not null default 'pending' check (status in ('pending','authorized','captured','failed','refunded')),
  amount_minor bigint not null check (amount_minor > 0),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  provider_reference text,
  created_at timestamptz not null default now(),
  foreign key (organization_id,sale_id) references public.pos_sales(organization_id,id) on delete cascade
);
create table if not exists public.pos_stock_movements (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  location_id uuid not null,
  product_id uuid not null,
  movement_type text not null check (movement_type in ('opening','purchase','sale','return','adjustment','transfer_in','transfer_out')),
  quantity_delta numeric(14,3) not null check (quantity_delta <> 0),
  reference_id uuid,
  note text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  foreign key (organization_id,location_id) references public.pos_locations(organization_id,id),
  foreign key (organization_id,product_id) references public.pos_products(organization_id,id)
);
create table if not exists public.pos_audit_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  actor_user_id uuid references auth.users(id),
  event_type text not null,
  entity_type text not null,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Tenant isolation. No browser-side policies permit committing sales or stock changes.
do $$
declare t text;
begin
  foreach t in array array['pos_organizations','pos_memberships','pos_locations','pos_registers','pos_products','pos_inventory','pos_customers','pos_sales','pos_sale_items','pos_tenders','pos_stock_movements','pos_audit_events'] loop
    execute format('alter table public.%I enable row level security',t);
  end loop;
end $$;

drop policy if exists pos_org_read on public.pos_organizations;
create policy pos_org_read on public.pos_organizations for select to authenticated using (public.pos_is_member(id));
drop policy if exists pos_membership_read on public.pos_memberships;
create policy pos_membership_read on public.pos_memberships for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_locations_read on public.pos_locations;
create policy pos_locations_read on public.pos_locations for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_locations_manage on public.pos_locations;
create policy pos_locations_manage on public.pos_locations for all to authenticated using (public.pos_has_role(organization_id,array['owner','admin','manager'])) with check (public.pos_has_role(organization_id,array['owner','admin','manager']));
drop policy if exists pos_registers_read on public.pos_registers;
create policy pos_registers_read on public.pos_registers for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_registers_manage on public.pos_registers;
create policy pos_registers_manage on public.pos_registers for all to authenticated using (public.pos_has_role(organization_id,array['owner','admin','manager'])) with check (public.pos_has_role(organization_id,array['owner','admin','manager']));
drop policy if exists pos_products_read on public.pos_products;
create policy pos_products_read on public.pos_products for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_products_manage on public.pos_products;
create policy pos_products_manage on public.pos_products for all to authenticated using (public.pos_has_role(organization_id,array['owner','admin','manager','inventory'])) with check (public.pos_has_role(organization_id,array['owner','admin','manager','inventory']));
drop policy if exists pos_inventory_read on public.pos_inventory;
create policy pos_inventory_read on public.pos_inventory for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_customers_access on public.pos_customers;
create policy pos_customers_access on public.pos_customers for all to authenticated using (public.pos_is_member(organization_id)) with check (public.pos_is_member(organization_id));
drop policy if exists pos_sales_read on public.pos_sales;
create policy pos_sales_read on public.pos_sales for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_sale_items_read on public.pos_sale_items;
create policy pos_sale_items_read on public.pos_sale_items for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_tenders_read on public.pos_tenders;
create policy pos_tenders_read on public.pos_tenders for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_stock_movements_read on public.pos_stock_movements;
create policy pos_stock_movements_read on public.pos_stock_movements for select to authenticated using (public.pos_is_member(organization_id));
drop policy if exists pos_audit_read on public.pos_audit_events;
create policy pos_audit_read on public.pos_audit_events for select to authenticated using (public.pos_is_member(organization_id));

revoke all on public.pos_organizations,public.pos_memberships,public.pos_locations,public.pos_registers,public.pos_products,public.pos_inventory,public.pos_customers,public.pos_sales,public.pos_sale_items,public.pos_tenders,public.pos_stock_movements,public.pos_audit_events from anon;
grant select on public.pos_organizations,public.pos_memberships,public.pos_locations,public.pos_registers,public.pos_products,public.pos_inventory,public.pos_sales,public.pos_sale_items,public.pos_tenders,public.pos_stock_movements,public.pos_audit_events to authenticated;
grant select,insert,update,delete on public.pos_customers to authenticated;
grant insert,update,delete on public.pos_locations,public.pos_registers,public.pos_products to authenticated;
