import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
const read = (p) => readFile(new URL(p, import.meta.url), "utf8");

test("tenant tables are included in the RLS enablement block", async () => {
  const sql = await read("../supabase/migrations/001_tikpoint_core.sql");
  assert.match(sql, /foreach t in array array\[/i);
  assert.match(sql, /enable row level security/i);
  assert.match(sql, /revoke all on function public\.pos_is_member\(uuid\),public\.pos_has_role\(uuid,text\[\]\) from public,anon/i);
  assert.match(sql, /grant execute on function public\.pos_is_member\(uuid\),public\.pos_has_role\(uuid,text\[\]\) to authenticated/i);
  for (const table of ["pos_organizations","pos_memberships","pos_locations","pos_registers","pos_products","pos_inventory","pos_customers","pos_sales","pos_sale_items","pos_tenders","pos_stock_movements","pos_audit_events"]) {
    assert.ok(sql.includes("'" + table + "'"), table + " missing from RLS table list");
  }
});
test("browser roles cannot directly insert sales, tenders, or stock movements", async () => {
  const sql = await read("../supabase/migrations/001_tikpoint_core.sql");
  assert.doesNotMatch(sql, /grant[^;]*(insert|all)[^;]*pos_sales/i);
  assert.doesNotMatch(sql, /grant[^;]*(insert|all)[^;]*pos_tenders/i);
  assert.doesNotMatch(sql, /grant[^;]*(insert|all)[^;]*pos_stock_movements/i);
});
test("checkout UI never represents preview as a completed transaction", async () => {
  const app = await read("../src/App.tsx");
  assert.match(app, /not recorded as a sale/i);
  assert.match(app, /Demo mode/);
});

test("trusted checkout enforces tenant roles, idempotency, stock locks and pending card state", async () => {
  const sql = await read("../supabase/migrations/002_pos_atomic_checkout.sql");
  assert.match(sql, /security definer/i);
  assert.match(sql, /auth\.uid\(\)/i);
  assert.match(sql, /pos_has_role\(p_organization_id/i);
  assert.match(sql, /pg_advisory_xact_lock/i);
  assert.match(sql, /for update/i);
  assert.match(sql, /'pending_payment'/i);
  assert.match(sql, /revoke all on function public\.pos_commit_sale/i);
  assert.match(sql, /grant execute on function public\.pos_commit_sale[^;]*authenticated/i);
});

test("pending electronic payments reserve stock until backend-only finalization", async () => {
  const sql = await read("../supabase/migrations/002_pos_atomic_checkout.sql");
  assert.match(sql, /quantity_reserved/i);
  assert.match(sql, /'reservation_release'/i);
  assert.match(sql, /pos_finalize_tender/i);
  assert.match(sql, /revoke all on function public\.pos_finalize_tender[^;]*authenticated/i);
  assert.match(sql, /grant execute on function public\.pos_finalize_tender[^;]*service_role/i);
});

test("organization onboarding is server-side and grants ownership atomically", async () => {
  const sql = await read("../supabase/migrations/003_pos_organization_bootstrap.sql");
  assert.match(sql, /security definer/i);
  assert.match(sql, /auth\.uid\(\)/i);
  assert.match(sql, /insert into public\.pos_memberships[^;]*'owner'/i);
  assert.match(sql, /insert into public\.pos_registers/i);
  assert.match(sql, /grant execute on function public\.pos_create_organization[^;]*authenticated/i);
});

test("catalog and stock mutations require trusted organization roles", async () => {
  const sql = await read("../supabase/migrations/004_pos_operations.sql");
  assert.match(sql, /pos_create_product/i);
  assert.match(sql, /pos_adjust_inventory/i);
  assert.match(sql, /pos_has_role\(p_organization_id/i);
  assert.match(sql, /quantity_on_hand\+p_quantity_delta/i);
  assert.match(sql, /quantity_reserved/i);
  assert.match(sql, /pos_purchase_orders/i);
  assert.match(sql, /pos_register_shifts/i);
  assert.match(sql, /pos_returns/i);
});

test("register shifts gate sales and reconcile cash", async () => {
  const sql = await read("../supabase/migrations/004_pos_operations.sql");
  assert.match(sql, /pos_sales_require_open_shift/i);
  assert.match(sql, /pos_open_register_shift/i);
  assert.match(sql, /pos_close_register_shift/i);
  assert.match(sql, /expected_cash_minor/i);
  assert.match(sql, /pos_record_cash_movement/i);
});

test("purchasing and returns operations use trusted role-gated functions", async () => {
  const sql = await read("../supabase/migrations/005_pos_purchasing_returns.sql");
  for (const fn of ["pos_create_supplier","pos_create_purchase_order","pos_receive_purchase_order","pos_process_return","pos_finalize_refund"]) assert.ok(sql.includes(fn), fn);
  assert.match(sql, /pos_has_role\(p_organization_id/i);
  assert.match(sql, /quantity_received\+v_qty/i);
  assert.match(sql, /provider_event_id/i);
  assert.match(sql, /cash_out/i);
  assert.match(sql, /Open register shift required to issue a cash refund/i);
  assert.match(sql, /v_cash_shift_id/i);
  assert.match(sql, /grant execute on function public\.pos_finalize_refund[^;]*service_role/i);
});


test("invoice issuance is immutable, tenant-scoped and limited to paid sales", async () => {
  const sql = await read("../supabase/migrations/007_pos_invoices.sql");
  assert.match(sql, /alter table public\.pos_invoices enable row level security/i);
  assert.match(sql, /public\.pos_is_member\(organization_id\)/i);
  assert.match(sql, /v_sale\.status <> 'paid'/i);
  assert.match(sql, /unique \(organization_id,sale_id\)/i);
  assert.match(sql, /pos_issue_invoice/i);
  assert.match(sql, /pg_advisory_xact_lock/i);
  assert.match(sql, /revoke all on function public\.pos_issue_invoice\(uuid,uuid\) from public,anon/i);
  assert.match(sql, /grant execute on function public\.pos_issue_invoice\(uuid,uuid\) to authenticated/i);
  assert.match(sql, /invoice\.issued/i);
});
test("paid orders expose the trusted invoice issuance action", async () => {
  const app = await read("../src/App.tsx");
  assert.match(app, /pos_issue_invoice/i);
  assert.match(app, /Issue invoice/i);
});


test("workspace supports selecting active locations and registers", async () => {
  const app = await read("../src/App.tsx");
  assert.match(app, /aria-label="Active location"/);
  assert.match(app, /aria-label="Active register"/);
  assert.match(app, /preferredLocationId/);
  assert.match(app, /preferredRegisterId/);
  assert.match(app, /setLocationId\(e\.target\.value\)/);
  assert.match(app, /setShiftId\(""\)/);
  assert.match(app, /className="charge-button"[^>]*workspaceLoading/);
});

test("issued invoices can be retrieved from tenant-scoped snapshots and printed", async () => {
  const app = await read("../src/App.tsx");
  assert.match(app, /from\("pos_invoices"\)/);
  assert.match(app, /from\("pos_invoice_items"\)/);
  assert.match(app, /eq\("organization_id",organization\.id\)/);
  assert.match(app, /eq\("invoice_id",invoice\.id\)/);
  assert.match(app, /View invoice/);
  assert.match(app, /Print invoice/);
  assert.match(app, /invoice_number/);
  assert.match(app, /name_snapshot/);
  assert.match(app, /subtotal_minor/);
  assert.match(app, /tax_minor/);
  assert.match(app, /discount_minor/);
  assert.match(app, /total_minor/);
});

test("POS management policies avoid overlapping permissive SELECT rules", async () => {
  const sql = await read("../supabase/migrations/008_pos_policy_performance.sql");
  for (const table of ["pos_locations","pos_products","pos_registers","pos_suppliers"]) {
    assert.match(sql, new RegExp("drop policy if exists " + table + "_manage", "i"));
    assert.match(sql, new RegExp("create policy " + table + "_insert", "i"));
    assert.match(sql, new RegExp("create policy " + table + "_update", "i"));
    assert.match(sql, new RegExp("create policy " + table + "_delete", "i"));
  }
  assert.doesNotMatch(sql, /for select/i);
  assert.match(sql, /with check\s*\(public\.pos_has_role/i);
});


test("customer records are readable by members but writable only by operational roles", async () => {
  const sql = await read("../supabase/migrations/009_pos_customer_access_hardening.sql");
  assert.match(sql, /drop policy if exists pos_customers_access/i);
  assert.match(sql, /create policy pos_customers_read[\s\S]*for select[\s\S]*pos_is_member/i);
  assert.match(sql, /create policy pos_customers_insert[\s\S]*for insert[\s\S]*owner','admin','manager','cashier/i);
  assert.match(sql, /create policy pos_customers_update[\s\S]*for update[\s\S]*using[\s\S]*with check[\s\S]*owner','admin','manager','cashier/i);
  assert.match(sql, /create policy pos_customers_delete[\s\S]*for delete[\s\S]*owner','admin','manager/i);
  assert.doesNotMatch(sql, /for all/i);
});

test("configurable tax engine snapshots sale and invoice tax and refunds tax proportionally", async () => {
  const sql = await read("../supabase/migrations/010_pos_configurable_tax_engine.sql");
  assert.match(sql, /pos_tax_settings/i);
  assert.match(sql, /rate_bps integer not null default 0/i);
  assert.match(sql, /enabled boolean not null default false/i);
  assert.match(sql, /pos_update_tax_settings/i);
  assert.match(sql, /pos_commit_sale_with_tax/i);
  assert.match(sql, /pos_process_return_with_tax/i);
  assert.match(sql, /tax_refund_minor/i);
  assert.match(sql, /tax_rate_bps_snapshot/i);
  assert.match(sql, /pos_snapshot_invoice_item_tax/i);
  assert.match(sql, /revoke all on function public\.pos_commit_sale_with_tax[^;]*public,anon/i);
  assert.match(sql, /grant execute on function public\.pos_commit_sale_with_tax[^;]*authenticated/i);
});

test("team access RPCs enforce role hierarchy and do not expose direct membership writes", async () => {
  const sql = await read("../supabase/migrations/011_pos_team_access_management.sql");
  assert.match(sql, /pos_list_team_members/i);
  assert.match(sql, /pos_add_existing_team_member/i);
  assert.match(sql, /pos_update_team_member_role/i);
  assert.match(sql, /pos_remove_team_member/i);
  assert.match(sql, /auth\.users/i);
  assert.match(sql, /v_target_role='owner'/i);
  assert.match(sql, /Your role cannot assign the requested team role/i);
  assert.match(sql, /revoke all on function public\.pos_list_team_members/i);
  assert.match(sql, /grant execute on function public\.pos_list_team_members[^;]*authenticated/i);
});

test("product-level tax overrides and exemptions are snapshotted and applied by trusted checkout", async () => {
  const sql = await read("../supabase/migrations/012_pos_product_tax_overrides.sql");
  assert.match(sql, /tax_exempt boolean not null default false/i);
  assert.match(sql, /tax_rate_bps_override integer null/i);
  assert.match(sql, /pos_create_product_with_tax/i);
  assert.match(sql, /tax_rate_bps_snapshot/i);
  assert.match(sql, /tax_exempt_snapshot/i);
  assert.match(sql, /v_item\.tax_exempt/i);
  assert.match(sql, /coalesce\(v_item\.tax_rate_bps_override,v_rate\)/i);
  assert.match(sql, /pos_commit_sale_with_tax/i);
});

test("inventory roles cannot set tax exemptions or rate overrides on products", async () => {
  const sql = await read("../supabase/migrations/013_pos_product_tax_permission_hardening.sql");
  assert.match(sql, /p_tax_exempt or p_tax_rate_bps_override is not null/i);
  assert.match(sql, /pos_has_role\(p_organization_id,array\['owner','admin','manager'\]/i);
  assert.match(sql, /Not authorized to configure product tax settings/i);
  assert.match(sql, /pos_guard_product_tax_settings/i);
  assert.match(sql, /Not authorized to change product tax settings/i);
  assert.match(sql, /before update on public\.pos_products/i);
  assert.match(sql, /pos_update_product_tax_settings/i);
  assert.match(sql, /grant execute on function public\.pos_update_product_tax_settings[^;]*authenticated/i);
  assert.match(sql, /grant execute on function public\.pos_create_product_with_tax[^;]*authenticated/i);
});
