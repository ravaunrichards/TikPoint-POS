-- Immutable customer-facing invoice snapshots for paid POS sales.
create table if not exists public.pos_invoice_counters (
  organization_id uuid primary key references public.pos_organizations(id) on delete cascade,
  next_number bigint not null default 1 check (next_number > 0)
);

create table if not exists public.pos_invoices (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.pos_organizations(id) on delete cascade,
  sale_id uuid not null,
  invoice_number text not null,
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  customer_name text not null,
  customer_email text,
  customer_phone text,
  subtotal_minor bigint not null check (subtotal_minor >= 0),
  tax_minor bigint not null check (tax_minor >= 0),
  discount_minor bigint not null check (discount_minor >= 0),
  total_minor bigint not null check (total_minor >= 0),
  issued_by uuid not null references auth.users(id),
  issued_at timestamptz not null default now(),
  unique (organization_id,id),
  unique (organization_id,invoice_number),
  unique (organization_id,sale_id),
  foreign key (organization_id,sale_id) references public.pos_sales(organization_id,id)
);

create table if not exists public.pos_invoice_items (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  invoice_id uuid not null,
  sku_snapshot text not null,
  name_snapshot text not null,
  quantity numeric(14,3) not null check (quantity > 0),
  unit_price_minor bigint not null check (unit_price_minor >= 0),
  line_total_minor bigint not null check (line_total_minor >= 0),
  foreign key (organization_id,invoice_id) references public.pos_invoices(organization_id,id) on delete cascade
);

alter table public.pos_invoice_counters enable row level security;
alter table public.pos_invoices enable row level security;
alter table public.pos_invoice_items enable row level security;

drop policy if exists pos_invoices_read on public.pos_invoices;
create policy pos_invoices_read on public.pos_invoices for select to authenticated
  using (public.pos_is_member(organization_id));
drop policy if exists pos_invoice_items_read on public.pos_invoice_items;
create policy pos_invoice_items_read on public.pos_invoice_items for select to authenticated
  using (public.pos_is_member(organization_id));

revoke all on public.pos_invoice_counters,public.pos_invoices,public.pos_invoice_items from public,anon,authenticated;
grant select on public.pos_invoices,public.pos_invoice_items to authenticated;

create or replace function public.pos_issue_invoice(p_organization_id uuid,p_sale_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_user uuid := auth.uid();
  v_sale public.pos_sales%rowtype;
  v_customer record;
  v_existing public.pos_invoices%rowtype;
  v_invoice_id uuid;
  v_number bigint;
  v_invoice_number text;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager','cashier']) then
    raise exception 'Not authorized to issue invoices';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(p_organization_id::text||':invoice:'||p_sale_id::text,0));
  select * into v_existing from public.pos_invoices
    where organization_id=p_organization_id and sale_id=p_sale_id;
  if found then
    return jsonb_build_object('invoice_id',v_existing.id,'invoice_number',v_existing.invoice_number,'issued_at',v_existing.issued_at,'replayed',true);
  end if;

  select * into v_sale from public.pos_sales
    where organization_id=p_organization_id and id=p_sale_id
    for share;
  if not found then raise exception 'Sale not found'; end if;
  if v_sale.status <> 'paid' then raise exception 'Only fully paid sales can be invoiced'; end if;

  select coalesce(c.display_name,o.name) as customer_name,c.email,c.phone
    into v_customer
    from public.pos_organizations o
    left join public.pos_customers c on c.organization_id=o.id and c.id=v_sale.customer_id
    where o.id=p_organization_id;
  if not found then raise exception 'Organization not found'; end if;

  insert into public.pos_invoice_counters(organization_id,next_number)
    values(p_organization_id,2)
    on conflict (organization_id) do update
      set next_number=public.pos_invoice_counters.next_number+1
    returning next_number-1 into v_number;
  v_invoice_number := 'INV-'||to_char(v_sale.created_at at time zone 'UTC','YYYY')||'-'||lpad(v_number::text,6,'0');

  insert into public.pos_invoices(
    organization_id,sale_id,invoice_number,currency,customer_name,customer_email,customer_phone,
    subtotal_minor,tax_minor,discount_minor,total_minor,issued_by
  ) values (
    p_organization_id,p_sale_id,v_invoice_number,v_sale.currency,
    v_customer.customer_name,v_customer.email,v_customer.phone,
    v_sale.subtotal_minor,v_sale.tax_minor,v_sale.discount_minor,v_sale.total_minor,v_user
  ) returning id into v_invoice_id;

  insert into public.pos_invoice_items(organization_id,invoice_id,sku_snapshot,name_snapshot,quantity,unit_price_minor,line_total_minor)
    select organization_id,v_invoice_id,sku_snapshot,name_snapshot,quantity,unit_price_minor,line_total_minor
    from public.pos_sale_items
    where organization_id=p_organization_id and sale_id=p_sale_id;

  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'invoice.issued','invoice',v_invoice_id,
      jsonb_build_object('sale_id',p_sale_id,'invoice_number',v_invoice_number));

  return jsonb_build_object('invoice_id',v_invoice_id,'invoice_number',v_invoice_number,'issued_at',now(),'replayed',false);
end;
$$;

revoke all on function public.pos_issue_invoice(uuid,uuid) from public,anon;
grant execute on function public.pos_issue_invoice(uuid,uuid) to authenticated;
