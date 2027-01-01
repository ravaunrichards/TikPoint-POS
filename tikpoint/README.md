# TikPoint POS

TikPoint POS is a clean-room, standalone point-of-sale application. The new application is isolated under `tikpoint/` and does not copy, embed, or depend on AccuPoint binaries, source, documentation, or assets in the legacy repository root.

## Development

```sh
cd tikpoint
cp .env.example .env
npm install
npm run dev
npm test
npm run build
```

Without Supabase environment variables, the interface runs in clearly labelled demo mode. Demo cart actions are local previews only; they do not create sales, collect payments, decrement inventory, or represent completed transactions.

With Supabase configured, the application supports email/password authentication, first-business setup, live organization catalogue and inventory reads, active location/register selection, cash sale commits through the trusted database RPC, and idempotent invoice issuance for paid sales.

## Architecture

- React + TypeScript + Vite installable web app with a cached offline shell.
- Offline state is detected and live sales/inventory mutations are blocked while disconnected; a durable offline sale queue and conflict reconciliation are not yet enabled.
- Supabase Auth and optional public-key client.
- Tenant-scoped organizations, memberships, locations, registers, products, inventory, customers, sales, tenders, stock movements and audit events.
- Atomic checkout with database-derived prices, stock row locks, idempotency keys and audit records.
- Electronic tenders reserve stock and remain pending; only the backend payment-finalization function can mark them captured or release reservations after a verified provider event.
- Supplier, purchase-order, register-shift, cash-movement, return and refund data structures.
- Trusted product creation and inventory adjustment RPCs with organization-role checks.
- Row-level security on tenant-owned tables, with customer writes limited to owner/admin/manager/cashier and customer deletion limited to owner/admin/manager.
- Team directory and role management for existing TIKORA accounts, with server-enforced owner/admin/manager permission hierarchy. Email invitations are not yet implemented.

## Payment and deployment safety

- Cash checkout can be recorded by an authenticated cashier after cash is received.
- An organization-wide tax rate can be configured by an owner/admin/manager with inclusive or exclusive pricing. Products can inherit the organization rate, use a product-specific override, or be tax-exempt. Only owners, admins and managers can set or change product tax treatment; inventory users can still create ordinary products. Tax defaults to disabled at 0%; confirm local legal rates, exemptions, and tax classes before enabling. Each new sale, invoice, and refund uses the original transaction's tax snapshot.
- Card/wallet checkout is not exposed in the current UI. Provider-specific checkout and signed webhook adapters must be configured before enabling it.
- `pos_finalize_tender` is service-role-only. A provider adapter must verify the provider's signature and event authenticity before calling it.
- Cash refunds can be recorded by an authorized cashier. Electronic refunds remain pending until a provider-specific signed webhook adapter is configured; service-role finalization RPCs are not exposed to browser clients.
- Configure environment variables in the deployment provider, not in source control.
- Never expose service-role or payment-provider secrets through `VITE_*`.
- TikPoint POS must use the exact same Supabase project AND the exact same `main` database branch as TIKORA. Do not create a separate Supabase project, staging branch, preview branch, or separate Auth environment. All thirteen POS migrations are applied additively to the shared `main` branch; see [shared TIKORA Supabase deployment](./docs/SHARED_TIKORA_SUPABASE.md) for recorded versions and live verification.
- Do not deploy as a live transaction system until provider adapters, shift reconciliation, jurisdiction-specific product tax classes and exemptions, staff administration, multi-location operational validation, durable offline synchronization, advanced reporting, backup/restore, and end-to-end tests are completed.

## CI

The GitHub Actions workflow installs dependencies, runs application safety tests, applies migrations to PostgreSQL 16 with Supabase auth-role stubs, tests tenant isolation, organization bootstrap, checkout idempotency, stock reservations, provider finalization, register cash reconciliation, purchasing/receiving, return/refund workflows and inventory adjustment, then builds and verifies the production bundle.

## Legacy repository notice

The repository root contains third-party legacy AccuPoint and unrelated archived assets. They are intentionally left untouched. Do not copy or redistribute legacy binaries, documents, skins, logs, or code without the relevant rights and written permission.
