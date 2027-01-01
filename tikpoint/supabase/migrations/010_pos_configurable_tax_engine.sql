-- Configurable, organization-scoped sales tax. Defaults to disabled/zero; no statutory rate is assumed.
create table if not exists public.pos_tax_settings (
  organization_id uuid primary key references public.pos_organizations(id) on delete cascade,
  enabled boolean not null default false,
  tax_label text not null default 'Tax' check (length(trim(tax_label)) between 1 and 40),
  rate_bps integer not null default 0 check (rate_bps between 0 and 10000),
  price_mode text not null default 'exclusive' check (price_mode in ('exclusive','inclusive')),
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);
alter table public.pos_tax_settings enable row level security;
drop policy if exists pos_tax_settings_read on public.pos_tax_settings;
create policy pos_tax_settings_read on public.pos_tax_settings for select to authenticated
  using (public.pos_is_member(organization_id));
revoke all on public.pos_tax_settings from public,anon,authenticated;
grant select on public.pos_tax_settings to authenticated;

alter table public.pos_sales
  add column if not exists tax_rate_bps integer not null default 0 check (tax_rate_bps between 0 and 10000),
  add column if not exists tax_mode text not null default 'exclusive' check (tax_mode in ('exclusive','inclusive')),
  add column if not exists tax_label text not null default 'Tax';
alter table public.pos_sale_items
  add column if not exists tax_minor bigint not null default 0 check (tax_minor >= 0);
alter table public.pos_return_items
  add column if not exists tax_refund_minor bigint not null default 0 check (tax_refund_minor >= 0);

create or replace function public.pos_update_tax_settings(
  p_organization_id uuid,p_enabled boolean,p_tax_label text,p_rate_bps integer,p_price_mode text
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_user uuid:=auth.uid();
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager']) then
    raise exception 'Not authorized to manage tax settings';
  end if;
  if p_enabled is null or p_rate_bps is null or p_rate_bps not between 0 and 10000
    or p_price_mode is null or p_price_mode not in ('exclusive','inclusive')
    or length(trim(coalesce(p_tax_label,''))) not between 1 and 40 then
    raise exception 'Invalid tax configuration';
  end if;
  insert into public.pos_tax_settings(organization_id,enabled,tax_label,rate_bps,price_mode,updated_by,updated_at)
    values(p_organization_id,p_enabled,trim(p_tax_label),p_rate_bps,p_price_mode,v_user,now())
    on conflict(organization_id) do update set enabled=excluded.enabled,tax_label=excluded.tax_label,
      rate_bps=excluded.rate_bps,price_mode=excluded.price_mode,updated_by=excluded.updated_by,updated_at=now();
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,metadata)
    values(p_organization_id,v_user,'tax.settings_updated','tax_settings',
      jsonb_build_object('enabled',p_enabled,'tax_label',trim(p_tax_label),'rate_bps',p_rate_bps,'price_mode',p_price_mode));
  return jsonb_build_object('enabled',p_enabled,'tax_label',trim(p_tax_label),'rate_bps',p_rate_bps,'price_mode',p_price_mode);
end
$function$;
revoke all on function public.pos_update_tax_settings(uuid,boolean,text,integer,text) from public,anon;
grant execute on function public.pos_update_tax_settings(uuid,boolean,text,integer,text) to authenticated;

-- Wrap the established atomic checkout so the original stock, shift, tender and idempotency
-- guarantees remain in force. Tax is snapshotted onto the sale and each sale line.
create or replace function public.pos_commit_sale_with_tax(
  p_organization_id uuid,p_location_id uuid,p_register_id uuid,p_items jsonb,
  p_payment_method text,p_idempotency_key uuid,p_customer_id uuid default null
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare
  v_result jsonb; v_sale_id uuid; v_settings public.pos_tax_settings%rowtype;
  v_sale public.pos_sales%rowtype; v_item record; v_line_tax bigint; v_tax_total bigint:=0;
  v_total bigint; v_rate integer:=0; v_mode text:='exclusive'; v_label text:='Tax';
begin
  select * into v_settings from public.pos_tax_settings where organization_id=p_organization_id;
  if found and v_settings.enabled then
    v_rate:=v_settings.rate_bps; v_mode:=v_settings.price_mode; v_label:=v_settings.tax_label;
  end if;
  v_result:=public.pos_commit_sale(p_organization_id,p_location_id,p_register_id,p_items,p_payment_method,p_idempotency_key,p_customer_id);
  if coalesce((v_result->>'replayed')::boolean,false) then return v_result; end if;
  v_sale_id:=(v_result->>'sale_id')::uuid;
  select * into v_sale from public.pos_sales where id=v_sale_id and organization_id=p_organization_id for update;
  if not found then raise exception 'Committed sale could not be loaded'; end if;

  for v_item in select id,line_total_minor from public.pos_sale_items
    where organization_id=p_organization_id and sale_id=v_sale_id order by id for update
  loop
    if v_rate=0 then v_line_tax:=0;
    elsif v_mode='inclusive' then v_line_tax:=round(v_item.line_total_minor::numeric*v_rate/(10000+v_rate))::bigint;
    else v_line_tax:=round(v_item.line_total_minor::numeric*v_rate/10000)::bigint;
    end if;
    update public.pos_sale_items set tax_minor=v_line_tax where id=v_item.id;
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

-- Returns use the tax actually charged on the original sale line, not the current tax configuration.
create or replace function public.pos_process_return_with_tax(
  p_organization_id uuid,p_sale_id uuid,p_reason text,p_method text,p_items jsonb
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare
  v_result jsonb; v_return_id uuid; v_sale public.pos_sales%rowtype;
  v_line record; v_previous_qty numeric(14,3); v_line_tax bigint; v_tax_total bigint:=0;
  v_return_total bigint; v_processed_total bigint;
begin
  v_result:=public.pos_process_return(p_organization_id,p_sale_id,p_reason,p_method,p_items);
  v_return_id:=(v_result->>'return_id')::uuid;
  select * into v_sale from public.pos_sales where id=p_sale_id and organization_id=p_organization_id for update;
  if not found then raise exception 'Original sale not found'; end if;

  for v_line in
    select ri.id as return_item_id,ri.sale_item_id,ri.quantity,si.quantity as sold_quantity,
      si.tax_minor,si.line_total_minor
    from public.pos_return_items ri
    join public.pos_sale_items si on si.id=ri.sale_item_id and si.organization_id=ri.organization_id
    where ri.organization_id=p_organization_id and ri.return_id=v_return_id
    for update of ri
  loop
    select coalesce(sum(pri.quantity),0) into v_previous_qty
    from public.pos_return_items pri
    join public.pos_returns pr on pr.id=pri.return_id and pr.organization_id=pri.organization_id
    where pri.organization_id=p_organization_id and pri.sale_item_id=v_line.sale_item_id
      and pr.status='processed' and pr.id<>v_return_id;
    select coalesce(sum(pri.tax_refund_minor),0) into v_processed_total
    from public.pos_return_items pri
    join public.pos_returns pr on pr.id=pri.return_id and pr.organization_id=pri.organization_id
    where pri.organization_id=p_organization_id and pri.sale_item_id=v_line.sale_item_id
      and pr.status='processed' and pr.id<>v_return_id;
    v_line_tax:=round(v_line.tax_minor::numeric*(v_previous_qty+v_line.quantity)/v_line.sold_quantity)::bigint-v_processed_total;
    if v_line_tax<0 then raise exception 'Calculated tax refund cannot be negative'; end if;
    update public.pos_return_items set tax_refund_minor=v_line_tax where id=v_line.return_item_id;
    v_tax_total:=v_tax_total+v_line_tax;
  end loop;

  if v_tax_total>0 and v_sale.tax_mode='exclusive' then
    update public.pos_returns set refund_total_minor=refund_total_minor+v_tax_total where id=v_return_id;
    update public.pos_refunds set amount_minor=amount_minor+v_tax_total where return_id=v_return_id;
    if p_method='cash' then
      update public.pos_cash_movements set amount_minor=amount_minor+v_tax_total
      where id=(
        select cm.id from public.pos_cash_movements cm
        join public.pos_register_shifts sh on sh.id=cm.shift_id and sh.organization_id=cm.organization_id
        where cm.organization_id=p_organization_id and cm.reason='Cash refund for return '||v_sale.receipt_number
          and sh.register_id=v_sale.register_id and cm.movement_type='cash_out'
        order by cm.created_at desc,cm.id desc limit 1
      );
    end if;
  end if;
  select coalesce(sum(rf.amount_minor),0) into v_processed_total
    from public.pos_refunds rf join public.pos_returns r on r.id=rf.return_id and r.organization_id=rf.organization_id
    where r.sale_id=p_sale_id and rf.status='processed';
  if v_processed_total>=v_sale.total_minor then
    update public.pos_sales set status='refunded' where id=p_sale_id;
  end if;
  v_return_total:=coalesce((v_result->>'refund_total_minor')::bigint,0)+case when v_sale.tax_mode='exclusive' then v_tax_total else 0 end;
  update public.pos_audit_events set metadata=metadata||jsonb_build_object('refund_total_minor',v_return_total,'tax_refund_minor',v_tax_total,'tax_mode',v_sale.tax_mode)
    where organization_id=p_organization_id and entity_type='return' and entity_id=v_return_id and event_type='sale.returned';
  return v_result||jsonb_build_object('refund_total_minor',v_return_total,'tax_refund_minor',v_tax_total);
end
$function$;
revoke all on function public.pos_process_return_with_tax(uuid,uuid,text,text,jsonb) from public,anon;
grant execute on function public.pos_process_return_with_tax(uuid,uuid,text,text,jsonb) to authenticated;


-- Preserve tax treatment on issued invoices and their line snapshots.
alter table public.pos_invoices
  add column if not exists tax_rate_bps_snapshot integer not null default 0 check (tax_rate_bps_snapshot between 0 and 10000),
  add column if not exists tax_mode_snapshot text not null default 'exclusive' check (tax_mode_snapshot in ('exclusive','inclusive')),
  add column if not exists tax_label_snapshot text not null default 'Tax';
alter table public.pos_invoice_items
  add column if not exists tax_minor bigint not null default 0 check (tax_minor >= 0);

create or replace function public.pos_snapshot_invoice_tax()
returns trigger language plpgsql security definer set search_path=pg_catalog,public
as $function$
begin
  select s.tax_rate_bps,s.tax_mode,s.tax_label
    into new.tax_rate_bps_snapshot,new.tax_mode_snapshot,new.tax_label_snapshot
  from public.pos_sales s
  where s.organization_id=new.organization_id and s.id=new.sale_id;
  return new;
end
$function$;
drop trigger if exists pos_invoice_tax_snapshot on public.pos_invoices;
create trigger pos_invoice_tax_snapshot before insert on public.pos_invoices
  for each row execute function public.pos_snapshot_invoice_tax();

create or replace function public.pos_snapshot_invoice_item_tax()
returns trigger language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_sale_id uuid;
begin
  select i.sale_id into v_sale_id from public.pos_invoices i
    where i.organization_id=new.organization_id and i.id=new.invoice_id;
  select si.tax_minor into new.tax_minor from public.pos_sale_items si
    where si.organization_id=new.organization_id and si.sale_id=v_sale_id
      and si.sku_snapshot=new.sku_snapshot and si.name_snapshot=new.name_snapshot
      and si.quantity=new.quantity and si.unit_price_minor=new.unit_price_minor;
  return new;
end
$function$;
drop trigger if exists pos_invoice_item_tax_snapshot on public.pos_invoice_items;
create trigger pos_invoice_item_tax_snapshot before insert on public.pos_invoice_items
  for each row execute function public.pos_snapshot_invoice_item_tax();

revoke all on function public.pos_snapshot_invoice_tax(),public.pos_snapshot_invoice_item_tax() from public,anon,authenticated;
