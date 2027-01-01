-- Split broad ALL policies so SELECT uses the member-read policy only.
-- Management permissions remain restricted to the same elevated roles.
begin;

drop policy if exists pos_locations_manage on public.pos_locations;
create policy pos_locations_insert on public.pos_locations
  for insert to authenticated
  with check (public.pos_has_role(organization_id, array['owner','admin','manager']));
create policy pos_locations_update on public.pos_locations
  for update to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager']))
  with check (public.pos_has_role(organization_id, array['owner','admin','manager']));
create policy pos_locations_delete on public.pos_locations
  for delete to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager']));

drop policy if exists pos_products_manage on public.pos_products;
create policy pos_products_insert on public.pos_products
  for insert to authenticated
  with check (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']));
create policy pos_products_update on public.pos_products
  for update to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']))
  with check (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']));
create policy pos_products_delete on public.pos_products
  for delete to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']));

drop policy if exists pos_registers_manage on public.pos_registers;
create policy pos_registers_insert on public.pos_registers
  for insert to authenticated
  with check (public.pos_has_role(organization_id, array['owner','admin','manager']));
create policy pos_registers_update on public.pos_registers
  for update to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager']))
  with check (public.pos_has_role(organization_id, array['owner','admin','manager']));
create policy pos_registers_delete on public.pos_registers
  for delete to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager']));

drop policy if exists pos_suppliers_manage on public.pos_suppliers;
create policy pos_suppliers_insert on public.pos_suppliers
  for insert to authenticated
  with check (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']));
create policy pos_suppliers_update on public.pos_suppliers
  for update to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']))
  with check (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']));
create policy pos_suppliers_delete on public.pos_suppliers
  for delete to authenticated
  using (public.pos_has_role(organization_id, array['owner','admin','manager','inventory']));

commit;
