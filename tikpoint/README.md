# TikPoint POS

TikPoint POS is a clean-room, standalone point-of-sale application. This implementation is original code and does not copy, embed, or depend on AccuPoint binaries, source, documentation, or assets in the legacy repository root.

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

## Architecture

- React + TypeScript + Vite frontend.
- Optional Supabase client using only the public anon key.
- Additive SQL foundation with organization membership, locations, registers, catalog, inventory, sales, tender records, stock movements and audit events.
- RLS is enabled on tenant-owned tables.
- Payment capture, fiscal receipts, and final sale commit require trusted server-side integrations and provider configuration. Never accept a browser claim as proof of payment.

## Security and deployment

- Configure environment variables in the deployment provider, not in source control.
- Never expose service-role or payment-provider secrets through `VITE_*`.
- Apply migrations to a staging Supabase project first and run the database test suite before production.
- Configure payment provider webhooks with signature verification and idempotency before enabling card payments.
- Do not deploy as a live transaction system until authenticated checkout, stock locking, receipt issuance, payment reconciliation, backup/restore and end-to-end tests are completed.

## Legacy repository notice

The repository root contains third-party legacy AccuPoint and unrelated archived assets. They are intentionally left untouched. The new application is isolated under `tikpoint/`; do not copy or redistribute legacy binaries, documents, skins, logs, or code without the relevant rights and written permission.
