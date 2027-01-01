-- Role-checked POS team directory and membership administration.
create or replace function public.pos_list_team_members(p_organization_id uuid)
returns table(user_id uuid,email text,role text,joined_at timestamptz)
language plpgsql security definer set search_path=pg_catalog,public,auth
as $function$
declare v_user uuid:=auth.uid();
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not public.pos_has_role(p_organization_id,array['owner','admin','manager']) then
    raise exception 'Not authorized to view team access';
  end if;
  return query
    select m.user_id,u.email::text,m.role::text,m.created_at
    from public.pos_memberships m
    left join auth.users u on u.id=m.user_id
    where m.organization_id=p_organization_id
    order by case m.role when 'owner' then 0 when 'admin' then 1 when 'manager' then 2 when 'cashier' then 3 else 4 end,m.created_at;
end
$function$;

create or replace function public.pos_add_existing_team_member(
  p_organization_id uuid,p_email text,p_role text
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public,auth
as $function$
declare
  v_actor uuid:=auth.uid(); v_actor_role text; v_target uuid;
begin
  if v_actor is null then raise exception 'Authentication required'; end if;
  select m.role into v_actor_role from public.pos_memberships m
    where m.organization_id=p_organization_id and m.user_id=v_actor;
  if not found or v_actor_role not in ('owner','admin','manager') then raise exception 'Not authorized to manage team access'; end if;
  if length(trim(coalesce(p_email,''))) not between 3 and 254 or position('@' in p_email)=0 then raise exception 'A valid existing account email is required'; end if;
  if p_role is null or p_role not in ('admin','manager','cashier','inventory') then raise exception 'Unsupported team role'; end if;
  if v_actor_role='owner' and p_role not in ('admin','manager','cashier','inventory')
    or v_actor_role='admin' and p_role not in ('manager','cashier','inventory')
    or v_actor_role='manager' and p_role not in ('cashier','inventory') then
    raise exception 'Your role cannot assign the requested team role';
  end if;
  select u.id into v_target from auth.users u where lower(u.email)=lower(trim(p_email)) limit 1;
  if v_target is null then raise exception 'No existing TIKORA account matches this email. The person must create an account before being added.'; end if;
  if exists(select 1 from public.pos_memberships m where m.organization_id=p_organization_id and m.user_id=v_target) then
    raise exception 'This account is already a member of the organization';
  end if;
  insert into public.pos_memberships(organization_id,user_id,role) values(p_organization_id,v_target,p_role);
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_actor,'team.member_added','membership',null,jsonb_build_object('user_id',v_target,'role',p_role));
  return jsonb_build_object('user_id',v_target,'role',p_role);
end
$function$;

create or replace function public.pos_update_team_member_role(
  p_organization_id uuid,p_target_user_id uuid,p_new_role text
)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_actor uuid:=auth.uid(); v_actor_role text; v_target_role text;
begin
  if v_actor is null then raise exception 'Authentication required'; end if;
  select role into v_actor_role from public.pos_memberships where organization_id=p_organization_id and user_id=v_actor;
  if not found or v_actor_role not in ('owner','admin','manager') then raise exception 'Not authorized to manage team access'; end if;
  select role into v_target_role from public.pos_memberships where organization_id=p_organization_id and user_id=p_target_user_id for update;
  if not found then raise exception 'Team member not found'; end if;
  if v_target_role='owner' then raise exception 'Owner access cannot be changed through team management'; end if;
  if p_new_role is null or p_new_role not in ('admin','manager','cashier','inventory') then raise exception 'Unsupported team role'; end if;
  if v_actor_role='owner' and p_new_role not in ('admin','manager','cashier','inventory')
    or v_actor_role='admin' and (p_new_role not in ('manager','cashier','inventory') or v_target_role='admin')
    or v_actor_role='manager' and (p_new_role not in ('cashier','inventory') or v_target_role not in ('cashier','inventory')) then
    raise exception 'Your role cannot assign the requested team role';
  end if;
  update public.pos_memberships set role=p_new_role where organization_id=p_organization_id and user_id=p_target_user_id;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_actor,'team.member_role_changed','membership',null,jsonb_build_object('user_id',p_target_user_id,'old_role',v_target_role,'new_role',p_new_role));
  return jsonb_build_object('user_id',p_target_user_id,'old_role',v_target_role,'new_role',p_new_role);
end
$function$;

create or replace function public.pos_remove_team_member(p_organization_id uuid,p_target_user_id uuid)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public
as $function$
declare v_actor uuid:=auth.uid(); v_actor_role text; v_target_role text;
begin
  if v_actor is null then raise exception 'Authentication required'; end if;
  select role into v_actor_role from public.pos_memberships where organization_id=p_organization_id and user_id=v_actor;
  if not found or v_actor_role not in ('owner','admin','manager') then raise exception 'Not authorized to manage team access'; end if;
  select role into v_target_role from public.pos_memberships where organization_id=p_organization_id and user_id=p_target_user_id for update;
  if not found then raise exception 'Team member not found'; end if;
  if v_target_role='owner' then raise exception 'Owner membership cannot be removed through team management'; end if;
  if v_actor_role='admin' and v_target_role in ('owner','admin')
    or v_actor_role='manager' and v_target_role not in ('cashier','inventory') then
    raise exception 'Your role cannot remove this team member';
  end if;
  delete from public.pos_memberships where organization_id=p_organization_id and user_id=p_target_user_id;
  insert into public.pos_audit_events(organization_id,actor_user_id,event_type,entity_type,entity_id,metadata)
    values(p_organization_id,v_actor,'team.member_removed','membership',null,jsonb_build_object('user_id',p_target_user_id,'old_role',v_target_role));
  return jsonb_build_object('user_id',p_target_user_id,'removed',true);
end
$function$;

revoke all on function public.pos_list_team_members(uuid),public.pos_add_existing_team_member(uuid,text,text),public.pos_update_team_member_role(uuid,uuid,text),public.pos_remove_team_member(uuid,uuid) from public,anon;
grant execute on function public.pos_list_team_members(uuid),public.pos_add_existing_team_member(uuid,text,text),public.pos_update_team_member_role(uuid,uuid,text),public.pos_remove_team_member(uuid,uuid) to authenticated;
