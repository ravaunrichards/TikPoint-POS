-- Restrict customer writes to operational roles while preserving member read access.
drop policy if exists pos_customers_access on public.pos_customers;
drop policy if exists pos_customers_read on public.pos_customers;
drop policy if exists pos_customers_insert on public.pos_customers;
drop policy if exists pos_customers_update on public.pos_customers;
drop policy if exists pos_customers_delete on public.pos_customers;

create policy pos_customers_read
  on public.pos_customers for select to authenticated
  using (public.pos_is_member(organization_id));

create policy pos_customers_insert
  on public.pos_customers for insert to authenticated
  with check (public.pos_has_role(organization_id,array['owner','admin','manager','cashier']));

create policy pos_customers_update
  on public.pos_customers for update to authenticated
  using (public.pos_has_role(organization_id,array['owner','admin','manager','cashier']))
  with check (public.pos_has_role(organization_id,array['owner','admin','manager','cashier']));

create policy pos_customers_delete
  on public.pos_customers for delete to authenticated
  using (public.pos_has_role(organization_id,array['owner','admin','manager']));
