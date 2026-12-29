import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (p) => readFile(new URL(p, import.meta.url), "utf8");

test("checkout is explicitly demo-only until trusted backend is configured", async () => {
  const app = await read("../src/App.tsx");
  assert.match(app, /Demo mode/);
  assert.match(app, /not recorded as a sale/i);
});
test("client environment never exposes privileged keys", async () => {
  const env = await read("../.env.example");
  assert.match(env, /NEVER put service-role keys/i);
  assert.doesNotMatch(env, /SERVICE_ROLE_KEY=/);
});
test("database foundation includes RLS and stock movement ledger", async () => {
  const sql = await read("../supabase/migrations/001_tikpoint_core.sql");
  assert.match(sql, /enable row level security/i);
  assert.match(sql, /stock_movements/i);
  assert.match(sql, /auth.uid()/i);
});
\ntest("reports include bounded period filters, gross paid totals and CSV export", async () => { const app = await read("../src/App.tsx"); assert.match(app,/Last 7 days/); assert.match(app,/Last 30 days/); assert.match(app,/Last 90 days/); assert.match(app,/Export CSV/); assert.match(app,/Gross paid-sale value/); assert.match(app,/subtotal_minor,tax_minor,discount_minor,total_minor/); });\n