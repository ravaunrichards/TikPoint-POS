-- Only owner/admin/manager may configure tax treatment on product creation.
create or replace function public.pos_create_product_with_tax(
  p_organization_id uuid,p_location_id uuid,p_sku text,p_barcode text,p_name text,p_category text,
  p_unit_price_minor bigint,p_currency text,p_initial_quantity numeric default 0,
  p_tax_exempt boolean default false,p_tax_rate_bps_override integer default null
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_result jsonb; v_product_id uuid; v_user uuid:=auth.uid();
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_tax_exempt is null or (p_tax_rate_bps_override is not null and p_tax_rate_bps_override not between 0 and 10000) then
    raise exception 'Invalid product tax configuration';
  end if;
  if (p_tax_exempt or p_tax_rate_bps_override is not null)
    and not public.pos_has_role(p_organization_id,array['owner','admin','manager']) then
    raise exception 'Not authorized to configure product tax settings';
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


create or replace function public.pos_guard_product_tax_settings()
returns trigger language plpgsql security definer set search_path=pg_catalog,public
as $function$
begin
  if (new.tax_exempt is distinct from old.tax_exempt
      or new.tax_rate_bps_override is distinct from old.tax_rate_bps_override)
    and not public.pos_has_role(old.organization_id,array['owner','admin','manager']) then
    raise exception 'Not authorized to change product tax settings';
  end if;
  return new;
end
$function$;
drop trigger if exists pos_guard_product_tax_settings on public.pos_products;
create trigger pos_guard_product_tax_settings before update on public.pos_products
  for each row execute function public.pos_guard_product_tax_settings();
revoke all on function public.pos_guard_product_tax_settings() from public,anon,authenticated;


create or replace function public.pos_update_product_tax_settings(
  p_organization_id uuid,p_product_id uuid,p_tax_exempt boolean,p_tax_rate_bps_override integer default null
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_user uuid:=auth.uid();
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager']) then
    raise exception 'Not authorized to configure product tax settings';
  end if;
  if p_tax_exempt is null or (p_tax_rate_bps_override is not null and p_tax_rate_bps_override not between 0 and 10000) then
    raise exception 'Invalid product tax configuration';
  end if;
  update public.pos_products set tax_exempt=p_tax_exempt,
    tax_rate_bps_override=case when p_tax_exempt then null else p_tax_rate_bps_override end
    where organization_id=p_organization_id and id=p_product_id;
  if not found then raise exception 'Product not found'; end if;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_user,'product.tax_settings_updated','product',p_product_id,
      jsonb_build_object('tax_exempt',p_tax_exempt,'tax_rate_bps_override',case when p_tax_exempt then null else p_tax_rate_bps_override end));
  return jsonb_build_object('product_id',p_product_id,'tax_exempt',p_tax_exempt,'tax_rate_bps_override',case when p_tax_exempt then null else p_tax_rate_bps_override end);
end
$function$;
revoke all on function public.pos_update_product_tax_settings(uuid,uuid,boolean,integer) from public,anon;
grant execute on function public.pos_update_product_tax_settings(uuid,uuid,boolean,integer) to authenticated;
