-- Cash refunds must be reflected as cash-out movements in an open register shift.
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

