import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
const read = (p) => readFile(new URL(p, import.meta.url), "utf8");

test("tenant tables are included in the RLS enablement block", async () => {
  const sql = await read("../supabase/migrations/001_tikpoint_core.sql");
  assert.match(sql, /foreach t in array array\[/i);
  assert.match(sql, /enable row level security/i);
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
