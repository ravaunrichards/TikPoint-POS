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
  v_invoice jsonb;
  v_invoice_replay jsonb;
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

  v_invoice := public.pos_issue_invoice('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',(v_result->>'sale_id')::uuid);
  if coalesce(v_invoice->>'invoice_number','') = '' or v_invoice->>'replayed' <> 'false' then
    raise exception 'Paid sale invoice was not issued: %',v_invoice;
  end if;
  v_invoice_replay := public.pos_issue_invoice('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',(v_result->>'sale_id')::uuid);
  if v_invoice_replay->>'invoice_id' <> v_invoice->>'invoice_id' or v_invoice_replay->>'replayed' <> 'true' then
    raise exception 'Invoice issuance retry was not idempotent: %',v_invoice_replay;
  end if;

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

do $test$
declare v_sale uuid; v_sale_item uuid; v_result jsonb; v_qty numeric; v_shift uuid; v_count integer;
begin
  v_shift:=(public.pos_open_register_shift('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc',1000)->>'shift_id')::uuid;
  select id into v_sale from public.pos_sales where idempotency_key='99999999-9999-4999-8999-999999999991';
  select id into v_sale_item from public.pos_sale_items where sale_id=v_sale;
  v_result:=public.pos_process_return(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_sale,'Customer return','cash',
    jsonb_build_array(jsonb_build_object('sale_item_id',v_sale_item,'quantity',1,'restock',true))
  );
  if (v_result->>'refund_total_minor')::bigint<>1000 or v_result->>'refund_status'<>'processed' then
    raise exception 'Cash return did not process correctly: %',v_result;
  end if;
  select quantity_on_hand into v_qty from public.pos_inventory where product_id='dddddddd-dddd-4ddd-8ddd-dddddddddddd';
  if v_qty<>9 then raise exception 'Returned stock was not restocked'; end if;
  select count(*) into v_count from public.pos_cash_movements where shift_id=v_shift and movement_type='cash_out' and amount_minor=1000;
  if v_count<>1 then raise exception 'Cash refund was not recorded as a drawer cash-out movement'; end if;
  v_result:=public.pos_close_register_shift(v_shift,0);
  if (v_result->>'expected_cash_minor')::bigint<>0 or (v_result->>'difference_minor')::bigint<>0 then
    raise exception 'Cash refund drawer reconciliation mismatch: %',v_result;
  end if;
  begin
    perform public.pos_process_return(
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_sale,'Excess return','cash',
      jsonb_build_array(jsonb_build_object('sale_item_id',v_sale_item,'quantity',2,'restock',true))
    );
    raise exception 'Over-return unexpectedly succeeded';
  exception when raise_exception then
    if sqlerrm='Over-return unexpectedly succeeded' then raise; end if;
  end;

  select id into v_sale from public.pos_sales where idempotency_key='99999999-9999-4999-8999-999999999992';
  select id into v_sale_item from public.pos_sale_items where sale_id=v_sale;
  v_result:=public.pos_process_return(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_sale,'Card purchase return','card',
    jsonb_build_array(jsonb_build_object('sale_item_id',v_sale_item,'quantity',1,'restock',true))
  );
  if v_result->>'refund_status'<>'pending' then raise exception 'Card refund should remain pending for provider confirmation'; end if;
  select quantity_on_hand into v_qty from public.pos_inventory where product_id='eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee';
  if v_qty<>5 then raise exception 'Card return did not restock inventory'; end if;
end $test$;

reset role;
set role service_role;
do $test$
declare v_refund uuid; v_sale uuid; v_result jsonb;
begin
  select rf.id,r.sale_id into v_refund,v_sale
    from public.pos_refunds rf join public.pos_returns r on r.id=rf.return_id
    where r.sale_id=(select id from public.pos_sales where idempotency_key='99999999-9999-4999-8999-999999999992');
  v_result:=public.pos_finalize_refund(v_refund,'refund-event-success','refund-provider-ref',true);
  if v_result->>'status'<>'processed' then raise exception 'Verified refund webhook did not finalize'; end if;
  v_result:=public.pos_finalize_refund(v_refund,'refund-event-success','refund-provider-ref',true);
  if v_result->>'replayed'<>'true' then raise exception 'Refund webhook replay was not idempotent'; end if;
  if (select status from public.pos_sales where id=v_sale)<>'refunded' then raise exception 'Fully refunded sale status was not updated'; end if;
end $test$;
reset role;

set role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',false);
do $test$
declare v_result jsonb; v_product uuid; v_qty numeric; v_supplier uuid; v_po uuid; v_po_line uuid;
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
  v_result:=public.pos_create_supplier('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','CI Supplier','Buyer','supplier@example.test','8765550100','TAX-001');
  v_supplier:=(v_result->>'supplier_id')::uuid;
  v_result:=public.pos_create_purchase_order('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',v_supplier,'JMD',
    jsonb_build_array(jsonb_build_object('product_id',v_product,'quantity',10,'unit_cost_minor',500)));
  v_po:=(v_result->>'purchase_order_id')::uuid;
  select id into v_po_line from public.pos_purchase_order_items where purchase_order_id=v_po;
  v_result:=public.pos_receive_purchase_order('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_po,jsonb_build_array(jsonb_build_object('purchase_order_item_id',v_po_line,'quantity',4)));
  if v_result->>'status'<>'partially_received' then raise exception 'Partial purchase receipt status incorrect'; end if;
  v_result:=public.pos_receive_purchase_order('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_po,jsonb_build_array(jsonb_build_object('purchase_order_item_id',v_po_line,'quantity',6)));
  if v_result->>'status'<>'received' then raise exception 'Purchase order did not complete after final receipt'; end if;
  select quantity_on_hand into v_qty from public.pos_inventory where product_id=v_product;
  if v_qty<>16 then raise exception 'Purchase receiving did not update stock correctly: %',v_qty; end if;
  begin
    perform public.pos_receive_purchase_order('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_po,jsonb_build_array(jsonb_build_object('purchase_order_item_id',v_po_line,'quantity',1)));
    raise exception 'Receiving a completed purchase order unexpectedly succeeded';
  exception when raise_exception then
    if sqlerrm='Receiving a completed purchase order unexpectedly succeeded' then raise; end if;
  end;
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


-- Configurable tax is zero until explicitly configured; configured tax is snapshotted,
-- carried into invoices, and proportionally refunded using original sale-line tax.
set role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',false);
do $tax_test$
declare
  v_shift uuid; v_sale jsonb; v_sale_id uuid; v_line uuid; v_return jsonb; v_result jsonb; v_product uuid;
  v_invoice jsonb; v_tax bigint; v_total bigint; v_refund bigint; v_cash bigint;
begin
  v_shift:=(public.pos_open_register_shift('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc',10000)->>'shift_id')::uuid;
  perform public.pos_update_tax_settings('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',true,'Test Tax',1500,'exclusive');
  v_sale:=public.pos_commit_sale_with_tax(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    '[{"product_id":"dddddddd-dddd-4ddd-8ddd-dddddddddddd","quantity":3}]'::jsonb,'cash',
    '99999999-9999-4999-8999-999999999901'
  );
  v_sale_id:=(v_sale->>'sale_id')::uuid;
  if (v_sale->>'tax_minor')::bigint<>450 or (v_sale->>'total_minor')::bigint<>3450 then
    raise exception 'Exclusive tax calculation mismatch: %',v_sale;
  end if;
  select tax_minor into v_tax from public.pos_sale_items where sale_id=v_sale_id;
  if v_tax<>450 then raise exception 'Sale line tax snapshot mismatch'; end if;
  v_invoice:=public.pos_issue_invoice('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_sale_id);
  if not exists(select 1 from public.pos_invoices where id=(v_invoice->>'invoice_id')::uuid and tax_rate_bps_snapshot=1500 and tax_label_snapshot='Test Tax' and tax_mode_snapshot='exclusive' and tax_minor=450) then
    raise exception 'Invoice header did not preserve tax settings';
  end if;
  if not exists(select 1 from public.pos_invoice_items where invoice_id=(v_invoice->>'invoice_id')::uuid and tax_minor=450) then
    raise exception 'Invoice line did not preserve tax';
  end if;
  select id into v_line from public.pos_sale_items where sale_id=v_sale_id;
  v_return:=public.pos_process_return_with_tax('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_sale_id,'Tax partial return one','cash',
    jsonb_build_array(jsonb_build_object('sale_item_id',v_line,'quantity',1,'restock',true)));
  if (v_return->>'tax_refund_minor')::bigint<>150 or (v_return->>'refund_total_minor')::bigint<>1150 then
    raise exception 'First proportional tax refund mismatch: %',v_return;
  end if;
  v_return:=public.pos_process_return_with_tax('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',v_sale_id,'Tax partial return remainder','cash',
    jsonb_build_array(jsonb_build_object('sale_item_id',v_line,'quantity',2,'restock',true)));
  if (v_return->>'tax_refund_minor')::bigint<>300 or (v_return->>'refund_total_minor')::bigint<>2300 then
    raise exception 'Final proportional tax refund mismatch: %',v_return;
  end if;
  select coalesce(sum(amount_minor),0) into v_refund from public.pos_refunds where return_id in
    (select id from public.pos_returns where sale_id=v_sale_id) and status='processed';
  if v_refund<>3450 then raise exception 'Processed refunds do not equal tax-inclusive sale total: %',v_refund; end if;
  select coalesce(sum(amount_minor),0) into v_cash from public.pos_cash_movements where shift_id=v_shift and movement_type='cash_out';
  if v_cash<>3450 then raise exception 'Cash drawer did not record tax-inclusive refunds: %',v_cash; end if;
  if (select status from public.pos_sales where id=v_sale_id)<>'refunded' then raise exception 'Fully refunded taxed sale status was not updated'; end if;

  perform public.pos_update_tax_settings('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',true,'Test Inclusive Tax',1500,'inclusive');
  v_sale:=public.pos_commit_sale_with_tax(
    'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    '[{"product_id":"eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee","quantity":1}]'::jsonb,'cash',
    '99999999-9999-4999-8999-999999999902'
  );
  if (v_sale->>'tax_minor')::bigint<>326 or (v_sale->>'total_minor')::bigint<>2500 then
    raise exception 'Inclusive tax calculation mismatch: %',v_sale;
  end if;
  v_invoice:=public.pos_issue_invoice('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',(v_sale->>'sale_id')::uuid);
  if not exists(select 1 from public.pos_invoices where id=(v_invoice->>'invoice_id')::uuid and tax_rate_bps_snapshot=1500 and tax_mode_snapshot='inclusive' and tax_label_snapshot='Test Inclusive Tax') then
    raise exception 'Inclusive invoice tax treatment was not snapshotted';
  end if;
  select id into v_line from public.pos_sale_items where sale_id=(v_sale->>'sale_id')::uuid;
  v_return:=public.pos_process_return_with_tax('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',(v_sale->>'sale_id')::uuid,'Inclusive tax return','cash',
    jsonb_build_array(jsonb_build_object('sale_item_id',v_line,'quantity',1,'restock',true)));
  if (v_return->>'tax_refund_minor')::bigint<>326 or (v_return->>'refund_total_minor')::bigint<>2500 then
    raise exception 'Inclusive tax refund double-counted tax: %',v_return;
  end if;
  select coalesce(sum(amount_minor),0) into v_cash from public.pos_cash_movements where shift_id=v_shift and movement_type='cash_out';
  if v_cash<>5950 then raise exception 'Drawer tax refunds did not preserve the inclusive amount: %',v_cash; end if;

  -- Product-specific rate override and exemption override the organization default.
  v_result:=public.pos_create_product_with_tax('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'SKU-TAX-OVERRIDE',null,'Tax override item','Accessories',1000,'JMD',3,false,500);
  v_product:=(v_result->>'product_id')::uuid;
  v_sale:=public.pos_commit_sale_with_tax('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    jsonb_build_array(jsonb_build_object('product_id',v_product,'quantity',1)),'cash','99999999-9999-4999-8999-999999999903');
  if (v_sale->>'tax_minor')::bigint<>48 or (v_sale->>'total_minor')::bigint<>1000 then raise exception 'Product tax rate override mismatch: %',v_sale; end if;
  if not exists(select 1 from public.pos_sale_items where sale_id=(v_sale->>'sale_id')::uuid and tax_rate_bps_snapshot=500 and tax_mode_snapshot='inclusive' and not tax_exempt_snapshot) then
    raise exception 'Product tax rate was not snapshotted';
  end if;
  v_invoice:=public.pos_issue_invoice('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',(v_sale->>'sale_id')::uuid);
  if not exists(select 1 from public.pos_invoice_items where invoice_id=(v_invoice->>'invoice_id')::uuid and tax_rate_bps_snapshot=500 and tax_minor=48) then
    raise exception 'Invoice did not preserve product tax override';
  end if;

  v_result:=public.pos_create_product_with_tax('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
    'SKU-TAX-EXEMPT',null,'Tax exempt item','Accessories',1000,'JMD',3,true,null);
  v_product:=(v_result->>'product_id')::uuid;
  v_sale:=public.pos_commit_sale_with_tax('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cccccccc-cccc-4ccc-8ccc-cccccccccccc',
    jsonb_build_array(jsonb_build_object('product_id',v_product,'quantity',1)),'cash','99999999-9999-4999-8999-999999999904');
  if (v_sale->>'tax_minor')::bigint<>0 or (v_sale->>'total_minor')::bigint<>1000 then raise exception 'Product tax exemption mismatch: %',v_sale; end if;
  if not exists(select 1 from public.pos_sale_items where sale_id=(v_sale->>'sale_id')::uuid and tax_exempt_snapshot and tax_rate_bps_snapshot=0) then
    raise exception 'Product exemption was not snapshotted';
  end if;
  v_return:=public.pos_close_register_shift(v_shift,12000);
  if (v_return->>'expected_cash_minor')::bigint<>12000 or (v_return->>'difference_minor')::bigint<>0 then
    raise exception 'Tax-inclusive and product override sales did not reconcile the drawer: %',v_return;
  end if;
end $tax_test$;
reset role;


-- Existing-user team membership management respects the actor's role hierarchy.
update auth.users set email='pos-team-member@example.test'
where id='33333333-3333-4333-8333-333333333333';
set role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',false);
do $team_test$
declare v_result jsonb; v_count integer;
begin
  v_result:=public.pos_add_existing_team_member('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','pos-team-member@example.test','inventory');
  if v_result->>'role'<>'inventory' then raise exception 'Existing user was not added with inventory role: %',v_result; end if;
  select count(*) into v_count from public.pos_list_team_members('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
  if v_count<>3 then raise exception 'Team directory returned incorrect member count: %',v_count; end if;
  v_result:=public.pos_update_team_member_role('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','33333333-3333-4333-8333-333333333333','cashier');
  if v_result->>'new_role'<>'cashier' then raise exception 'Team role update failed: %',v_result; end if;
  v_result:=public.pos_remove_team_member('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','33333333-3333-4333-8333-333333333333');
  if v_result->>'removed'<>'true' then raise exception 'Team member removal failed: %',v_result; end if;
  select count(*) into v_count from public.pos_list_team_members('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
  if v_count<>2 then raise exception 'Removed team member still appears in directory'; end if;
end $team_test$;
reset role;
