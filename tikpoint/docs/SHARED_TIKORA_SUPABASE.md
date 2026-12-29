# Shared TIKORA Supabase deployment

TikPoint POS is a module in the TIKORA ecosystem. It must use the **same Supabase project and the same `main` database branch as TIKORA** for Auth, database, and shared account identity.

## Non-negotiable deployment rules

- Do not create a second Supabase project for TikPoint.
- Do not create a staging, preview, or development Supabase branch.
- Do not configure a separate Auth tenant or user pool.
- Apply POS schema changes additively to the shared TIKORA `main` branch.
- Keep every SQL migration version-controlled in this repository and include the matching migration in the TIKORA integration repository during the integration phase.
- Never expose service-role keys or payment provider secrets in `VITE_*` variables.

## Applied migrations

The following migrations have been applied to the shared TIKORA `main` branch:

| Migration | Recorded database version |
|---|---|
| `tikpoint_pos_core` | `20261229095658` |
| `tikpoint_pos_atomic_checkout` | `20261229095707` |
| `tikpoint_pos_organization_bootstrap` | `20261229095711` |
| `tikpoint_pos_operations` | `20261229095714` |
| `tikpoint_pos_purchasing_returns` | `20261229095718` |
| `tikpoint_pos_cash_refund_drawer_reconciliation` | `20261229095836` |
| `tikpoint_pos_invoices` | `20261229101147` |
| `tikpoint_pos_policy_performance` | `20261229110145` |
| `tikpoint_pos_customer_access_hardening` | `20261229115246` |

All POS tables use the `pos_*` namespace. The live schema check found no previous POS tables before installation. The original 20 POS tables have RLS enabled and policies; the three invoice tables also have RLS enabled. Migration 008 separates management INSERT/UPDATE/DELETE policies from SELECT policies on `pos_locations`, `pos_products`, `pos_registers`, and `pos_suppliers`. A live post-migration query verified exactly one SELECT policy per table. Anonymous table SELECT is not granted on invoice tables. The invoice issuance RPC denies anonymous execution, uses a fixed search path, and is executable by authenticated users only after organization-role validation. Provider-finalization RPCs remain restricted to `service_role`. Migration 009 replaces the broad customer `ALL` policy with separate member-read, owner/admin/manager/cashier insert-and-update, and owner/admin/manager delete policies. Inventory-only members retain customer read access but cannot change or delete customer records.

## Verification performed

A transaction-scoped live smoke test ran as an authenticated role against the shared `main` database. It exercised organization bootstrap, product creation, register opening, cash checkout, idempotent replay, supplier creation, purchase-order creation, partial receiving, a cash return/restock, and register cash reconciliation. The transaction was rolled back and a follow-up query confirmed no smoke-test organization remained. After invoice migration 007, a second transaction-scoped live smoke test created a cash sale, issued an invoice, verified its immutable line snapshot and idempotent retry, then rolled back. A follow-up query confirmed zero smoke-test organizations or invoices remained.

GitHub Actions run #155 passed the original ordered migrations 001–008 against PostgreSQL 16, application safety tests, RLS/checkout/idempotency/tender smoke tests, and production frontend build/output verification. Migration 009 was subsequently applied to the shared `main` database and is now included in the CI migration sequence with a dedicated source-level permission regression test; its new CI run must pass before the updated branch can be considered CI-verified.

## Operational constraints

Card/wallet processing and electronic refunds must remain disabled until signed provider-webhook handlers and provider credentials are configured. Offline writes are blocked; there is no durable offline queue yet. Invoice issuance is now implemented in migration 007 and verified on the shared `main` database. Tax/GCT, staff administration, advanced financial/operational reporting beyond the recent-sales dashboard, durable offline synchronization, production deployment, cross-origin SSO, and backup/restore validation remain incomplete. The POS dashboard now supports 7/30/90-day or all-loaded-sales filtering, daily activity summaries, average ticket, recorded tax/discount totals, and CSV export; it is limited to the latest 1,000 sales returned by the workspace query. Active location and register selectors are implemented in the frontend; multi-location operational validation remains pending.
