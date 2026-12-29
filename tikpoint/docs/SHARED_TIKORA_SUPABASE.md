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

All POS tables use the `pos_*` namespace. The live schema check found no previous POS tables before installation. All 20 POS tables now have RLS enabled and policies; anonymous table SELECT is not granted. POS RPCs deny anonymous execution; provider-finalization RPCs are restricted to `service_role`.

## Verification performed

A transaction-scoped live smoke test ran as an authenticated role against the shared `main` database. It exercised organization bootstrap, product creation, register opening, cash checkout, idempotent replay, supplier creation, purchase-order creation, partial receiving, a cash return/restock, and register cash reconciliation. The transaction was rolled back and a follow-up query confirmed no smoke-test organization remained.

GitHub Actions separately runs the same ordered SQL migrations against PostgreSQL 16 and checks RLS, checkout, idempotency, tender lifecycle, purchasing, returns, and the production frontend build.

## Operational constraints

Card/wallet processing and electronic refunds must remain disabled until signed provider-webhook handlers and provider credentials are configured. Offline writes are blocked; there is no durable offline queue yet. Tax/GCT, invoice issuance, staff administration, advanced reports, multiple location/register selection, and backup/restore validation are not represented as completed.
