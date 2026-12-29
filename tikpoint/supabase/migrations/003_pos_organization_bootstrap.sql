-- Secure self-service organization bootstrap. Membership and first register are created atomically.
create or replace function public.pos_create_organization(
  p_name text,
  p_currency text default 'JMD',
  p_location_name text default 'Main location',
  p_register_name text default 'Register 01'
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_user uuid := auth.uid();
  v_org uuid;
  v_location uuid;
  v_register uuid;
  v_name text := trim(coalesce(p_name,''));
  v_currency text := upper(trim(coalesce(p_currency,'JMD')));
  v_location_name text := trim(coalesce(p_location_name,'Main location'));
  v_register_name text := trim(coalesce(p_register_name,'Register 01'));
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if length(v_name) not between 2 and 120 then raise exception 'Organization name must contain 2 to 120 characters'; end if;
  if v_currency !~ '^[A-Z]{3}$' then raise exception 'Currency must be a valid three-letter code'; end if;
  if length(v_location_name) not between 1 and 100 then raise exception 'Location name is required'; end if;
  if length(v_register_name) not between 1 and 100 then raise exception 'Register name is required'; end if;

  insert into public.pos_organizations(name,base_currency) values(v_name,v_currency) returning id into v_org;
  insert into public.pos_memberships(organization_id,user_id,role) values(v_org,v_user,'owner');
  insert into public.pos_locations(organization_id,name) values(v_org,v_location_name) returning id into v_location;
  insert into public.pos_registers(organization_id,location_id,name) values(v_org,v_location,v_register_name) returning id into v_register;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(v_org,v_user,'organization.created','organization',v_org,jsonb_build_object('location_id',v_location,'register_id',v_register));
  return jsonb_build_object('organization_id',v_org,'location_id',v_location,'register_id',v_register,'currency',v_currency);
end;
$$;
revoke all on function public.pos_create_organization(text,text,text,text) from public, anon;
grant execute on function public.pos_create_organization(text,text,text,text) to authenticated;
