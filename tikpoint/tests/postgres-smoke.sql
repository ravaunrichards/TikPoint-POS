-- Executed by CI against a fresh PostgreSQL 16 instance with Supabase auth stubs.
insert into auth.users(id) values
 ('11111111-1111-4111-8111-111111111111'),
 ('22222222-2222-4222-8222-222222222222'),
 ('33333333-3333-4333-8333-333333333333');
insert into public.pos_organizations(id,name,base_currency)
 values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','TikPoint CI','JMD');
insert into public.pos_memberships(organization_id,user_id,role) values
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','11111111-1111-4111-8111-111111111111','owner'),
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','22222222-2222-4222-8222-222222222222','cashier');
insert into public.pos_locations(id,organization_id,name)
 values('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','Main');
insert into public.pos_registers(id,organization_id,location_id,name)
 values('cccccccc-cccc-4ccc-8ccc-cccccccccccc','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','Register 01');
insert into public.pos_products(id,organization_id,sku,name,unit_price_minor,currency)
 values
 ('dddddddd-dddd-4ddd-8ddd-dddddddddddd','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','SKU-1','Sample item',1000,'JMD'),
 ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','SKU-2','Card item',2500,'JMD');
insert into public.pos_inventory(organization_id,location_id,product_id,quantity_on_hand)
 values
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','dddddddd-dddd-4ddd-8ddd-dddddddddddd',10),
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee',5);

set role authenticated;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',false);
do $test$
declare
  v_result jsonb;
  v_replay jsonb;
  v_qty numeric;
  v_count integer;
  v_shift uuid;
begin
  v_shift := (public.pos_open_register_shift('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc',5000)->>'shift_id')::uuid;
  perform public.pos_record_cash_movement(v_shift,'cash_in',500,'Cash float addition');
  perform public.pos_record_cash_movement(v_shift,'cash_out',100,'Small cash expense');
  v_result := public.pos_commit_sale(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    '[{"product_id":"dddddddd-dddd-4ddd-8ddd-dddddddddddd","quantity":2}]'::jsonb,
    'cash',
    '99999999-9999-4999-8999-999999999991'
  );
  if v_result->>'status' <> 'paid' or v_result->>'payment_status' <> 'captured' then
    raise exception 'Cash sale did not commit as paid: %',v_result;
  end if;
  v_replay := public.pos_commit_sale(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    '[{"product_id":"dddddddd-dddd-4ddd-8ddd-dddddddddddd","quantity":2}]'::jsonb,
    'cash',
    '99999999-9999-4999-8999-999999999991'
  );
  if v_replay->>'replayed' <> 'true' then raise exception 'Idempotent retry was not replayed'; end if;
  select quantity_on_hand into v_qty from public.pos_inventory
   where product_id='dddddddd-dddd-4ddd-8ddd-dddddddddddd';
  if v_qty <> 8 then raise exception 'Stock was not decremented exactly once: %',v_qty; end if;
  select count(*) into v_count from public.pos_sales
   where idempotency_key='99999999-9999-4999-8999-999999999991';
  if v_count <> 1 then raise exception 'Duplicate sale created for idempotency key'; end if;

  v_result := public.pos_commit_sale(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    '[{"product_id":"eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee","quantity":1}]'::jsonb,
    'card',
    '99999999-9999-4999-8999-999999999992'
  );
  if v_result->>'status' <> 'pending_payment' or v_result->>'payment_status' <> 'pending' then
    raise exception 'Card payment was incorrectly treated as captured: %',v_result;
  end if;
  select quantity_on_hand into v_qty from public.pos_inventory
   where product_id='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  if v_qty <> 5 then raise exception 'Pending card tender incorrectly reduced on-hand stock'; end if;
  select quantity_reserved into v_qty from public.pos_inventory
   where product_id='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  if v_qty <> 1 then raise exception 'Pending card tender did not reserve stock'; end if;

  -- Create a second pending electronic sale to exercise failure and reservation release.
  v_result := public.pos_commit_sale(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    '[{"product_id":"eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee","quantity":1}]'::jsonb,
    'card',
    '99999999-9999-4999-8999-999999999995'
  );
  -- Browser can create a pending tender but cannot finalize provider events.
  begin
    perform public.pos_finalize_tender(
      (v_result->>'sale_id')::uuid,'provider-event-browser','provider-ref-browser',true
    );
    raise exception 'Authenticated browser role unexpectedly finalized provider payment';
  exception when insufficient_privilege then
    null;
  end;
  begin
    insert into public.pos_sales(organization_id,location_id,register_id,cashier_user_id,receipt_number,currency,idempotency_key)
    values('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc','22222222-2222-4222-8222-222222222222','FORBIDDEN','JMD','99999999-9999-4999-8999-999999999993');
    raise exception 'Browser role unexpectedly inserted a sale directly';
  exception when insufficient_privilege then
    null;
  end;
end $test$;


reset role;
set role service_role;
do $test$
declare v_result jsonb; v_replay jsonb; v_qty numeric; v_sale uuid;
begin
  select id into v_sale from public.pos_sales
   where idempotency_key='99999999-9999-4999-8999-999999999992';
  v_result := public.pos_finalize_tender(v_sale,'provider-event-success','provider-ref-success',true);
  if v_result->>'status' <> 'paid' or v_result->>'payment_status' <> 'captured' then
    raise exception 'Verified provider success did not finalize sale: %',v_result;
  end if;
  v_replay := public.pos_finalize_tender(v_sale,'provider-event-success','provider-ref-success',true);
  if v_replay->>'replayed' <> 'true' then raise exception 'Provider webhook replay was not idempotent'; end if;
  select quantity_on_hand into v_qty from public.pos_inventory
   where product_id='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  if v_qty <> 4 then raise exception 'Captured card sale did not deduct stock'; end if;
  select quantity_reserved into v_qty from public.pos_inventory
   where product_id='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  if v_qty <> 1 then raise exception 'Other pending sale reservation was not preserved'; end if;

  select id into v_sale from public.pos_sales
   where idempotency_key='99999999-9999-4999-8999-999999999995';
  perform public.pos_finalize_tender(v_sale,'provider-event-failed','provider-ref-failed',false);
  if (select status from public.pos_sales where id=v_sale) <> 'voided' then
    raise exception 'Failed payment did not void pending sale';
  end if;
  select quantity_reserved into v_qty from public.pos_inventory
   where product_id='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  if v_qty <> 0 then raise exception 'Failed payment did not release reserved stock'; end if;
  select quantity_on_hand into v_qty from public.pos_inventory
   where product_id='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  if v_qty <> 4 then raise exception 'Failed payment incorrectly deducted on-hand stock'; end if;
end $test$;

reset role;
set role authenticated;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',false);
do $test$
declare v_shift uuid; v_result jsonb; v_denied boolean:=false;
begin
  select id into v_shift from public.pos_register_shifts
   where register_id='cccccccc-cccc-4ccc-8ccc-cccccccccccc' and status='open';
  v_result:=public.pos_close_register_shift(v_shift,7400);
  if (v_result->>'expected_cash_minor')::bigint<>7400 or (v_result->>'difference_minor')::bigint<>0 then
    raise exception 'Register shift reconciliation mismatch: %',v_result;
  end if;
  begin
    perform public.pos_commit_sale('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc','[{"product_id":"dddddddd-dddd-4ddd-8ddd-dddddddddddd","quantity":1}]'::jsonb,'cash','99999999-9999-4999-8999-999999999996');
  exception when raise_exception then v_denied:=true;
  end;
  if not v_denied then raise exception 'Sale unexpectedly committed without an open register shift'; end if;
end $test$;

set role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',false);
do $test$
declare v_result jsonb; v_product uuid; v_qty numeric;
begin
  v_result:=public.pos_create_product(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
    'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'SKU-NEW','123456789012','Inventory test item','Accessories',750,'JMD',5
  );
  v_product:=(v_result->>'product_id')::uuid;
  perform public.pos_adjust_inventory('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',v_product,2,'Received opening stock');
  perform public.pos_adjust_inventory('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',v_product,-1,'Correct count');
  select quantity_on_hand into v_qty from public.pos_inventory where product_id=v_product;
  if v_qty<>6 then raise exception 'Inventory adjustment ledger produced incorrect stock: %',v_qty; end if;
  begin
    perform public.pos_adjust_inventory('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',v_product,-10,'Invalid negative stock test');
    raise exception 'Negative inventory adjustment unexpectedly succeeded';
  exception when raise_exception then
    if sqlerrm='Negative inventory adjustment unexpectedly succeeded' then raise; end if;
  end;
  select quantity_on_hand into v_qty from public.pos_inventory where product_id=v_product;
  if v_qty<>6 then raise exception 'Rejected adjustment changed stock'; end if;
end $test$;

select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',false);
do $test$
declare v_denied boolean:=false;
begin
  begin
    perform public.pos_create_product('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','CASHIER-SKU',null,'Forbidden product','Other',100,'JMD',0);
  exception when raise_exception then v_denied:=true;
  end;
  if not v_denied then raise exception 'Cashier unexpectedly created a product'; end if;
end $test$;
reset role;

set role authenticated;
select set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',false);
do $test$
declare v_denied boolean := false; v_visible integer; v_created jsonb; v_org_count integer;
begin
  select count(*) into v_visible from public.pos_products
   where organization_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
  if v_visible <> 0 then raise exception 'RLS exposed another tenant product rows'; end if;
  begin
    perform public.pos_commit_sale(
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
      'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
      'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
      '[{"product_id":"dddddddd-dddd-4ddd-8ddd-dddddddddddd","quantity":1}]'::jsonb,
      'cash',
      '99999999-9999-4999-8999-999999999994'
    );
  exception when raise_exception then v_denied := true;
  end;
  if not v_denied then raise exception 'Non-member unexpectedly committed a sale'; end if;
  v_created := public.pos_create_organization('New CI Business','JMD','First location','Front register');
  if coalesce(v_created->>'organization_id','')='' then raise exception 'Organization bootstrap returned no organization id'; end if;
  select count(*) into v_org_count from public.pos_organizations;
  if v_org_count <> 1 then raise exception 'New owner cannot see exactly their own organization'; end if;
end $test$;
reset role;
