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
| `tikpoint_pos_configurable_tax_engine` | `20261229142503` |
| `tikpoint_pos_team_access_management` | `20261229143148` |
| `tikpoint_pos_product_tax_overrides` | `20261229143757` |
| `tikpoint_pos_product_tax_permission_hardening` | `20261229144350` |

All POS tables use the `pos_*` namespace. The live schema check found no previous POS tables before installation. All 24 POS tables have RLS enabled and policies. Migration 008 separates management INSERT/UPDATE/DELETE policies from SELECT policies on `pos_locations`, `pos_products`, `pos_registers`, and `pos_suppliers`. A live post-migration query verified exactly one SELECT policy per table. Anonymous table SELECT is not granted on invoice tables. The invoice issuance RPC denies anonymous execution, uses a fixed search path, and is executable by authenticated users only after organization-role validation. Provider-finalization RPCs remain restricted to `service_role`. Migration 009 replaces the broad customer `ALL` policy with separate member-read, owner/admin/manager/cashier insert-and-update, and owner/admin/manager delete policies. Inventory-only members retain customer read access but cannot change or delete customer records. Migration 010 adds organization-scoped configurable tax settings, tax snapshots on sales and line items, tax-aware invoice header/line snapshots, and return calculations that proportionally refund the original sale-line tax. Tax settings are read-only to members through RLS and can be changed only through a role-checked RPC by owner/admin/manager. Migration 011 adds a secure team directory, existing-account membership, role updates and membership removal. Team RPCs are callable only by authenticated users and enforce an owner/admin/manager role hierarchy; owner membership is protected. Email invitations and acceptance links are not implemented yet. Migration 012 adds per-product tax exemptions and rate overrides, snapshots the applied rate and exemption at sale-line and invoice-line level, and only applies product overrides while the organization tax engine is enabled. Migration 013 restricts product tax exemption/rate configuration to owner/admin/manager through both creation/update RPCs and a database trigger that blocks direct product-tax column changes by inventory roles.

## Verification performed

A transaction-scoped live smoke test ran as an authenticated role against the shared `main` database. It exercised organization bootstrap, product creation, register opening, cash checkout, idempotent replay, supplier creation, purchase-order creation, partial receiving, a cash return/restock, and register cash reconciliation. The transaction was rolled back and a follow-up query confirmed no smoke-test organization remained. After invoice migration 007, a second transaction-scoped live smoke test created a cash sale, issued an invoice, verified its immutable line snapshot and idempotent retry, then rolled back. A follow-up query confirmed zero smoke-test organizations or invoices remained. After migration 010, a further transaction-scoped live test verified 15% exclusive tax, partial-return rounding across two returns, tax-aware invoice snapshots, 15% inclusive tax, inclusive refunds without double-counting tax, and cash drawer reconciliation. The test transaction was rolled back; follow-up queries confirmed zero test organizations, users, or tax settings remained. After migration 011, a transaction-scoped live test added an existing account, listed team members, changed a role, removed the member, and verified owner-role protection. It was rolled back and follow-up queries confirmed zero test organizations or users remained.

GitHub Actions push validation [#229](https://github.com/ravaunrichards/TikPoint-POS/actions/runs/52541854175) and pull-request validation [#230](https://github.com/ravaunrichards/TikPoint-POS/actions/runs/52541871115) both passed on the team-management branch head. They ran application safety tests, migrations 001–013 against PostgreSQL 16, RLS/checkout/idempotency/tender, organization and product tax/refund/invoice/drawer, and team-access smoke tests, production build, and build-output verification.

## Operational constraints

Card/wallet processing and electronic refunds must remain disabled until signed provider-webhook handlers and provider credentials are configured. Offline writes are blocked; there is no durable offline queue yet. Invoice issuance is now implemented in migration 007 and verified on the shared `main` database. The configurable tax engine supports an organization default rate plus per-product exemptions and rate overrides with exclusive or inclusive pricing. Jurisdiction-specific tax categories, multiple simultaneous tax components, compounding, and formal compliance validation remain incomplete. Inventory users can create normal products but cannot set or change tax exemptions/rates; this was verified in a live transaction. Managers can update tax treatment through the protected RPC. Email invitations and acceptance links are not implemented; team management currently adds users who already have a TIKORA account. Advanced financial/operational reporting beyond the recent-sales dashboard, durable offline synchronization, production deployment, cross-origin SSO, and backup/restore validation also remain incomplete. The POS dashboard now supports 7/30/90-day or all-loaded-sales filtering, daily activity summaries, average ticket, recorded tax/discount totals, and CSV export; it is limited to the latest 1,000 sales returned by the workspace query. Active location and register selectors are implemented in the frontend; multi-location operational validation remains pending.
