# `sn.eg-business-invoice-tracker`

Wave 1 business example kit based on the invoice generation and payment tracking workflow class.

## What It Demonstrates

- public form intake for invoices
- local-first invoice ledger in kit SQLite
- deterministic status classification (`draft`, `sent`, `paid`, `overdue`)
- JSON status endpoint for challenger and regression use

## Routes

- `/kt/sn/eg-business-invoice-tracker/`
- `/kt/sn/eg-business-invoice-tracker/fm/invoice`
- `/wh/business-invoices/status`

## Included Components

- `md/invoices.lua`: invoice ledger, status inference, and summary formatting.
- `fl/record_invoice.lua`: form-driven invoice create/update flow.
- `fl/status.lua`: JSON status flow for challenger and operator polling.

## Skill Twins

- `md/invoices.lua.md`
- `fl/record_invoice.lua.md`
- `fl/status.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Kit SQLite enabled | Stores invoice state locally with no external SaaS dependency |
| `sn.db` | Required | Used for invoice persistence and status rollups |

## Test Coverage

- `md/invoices_test.lua`
- `fl/record_invoice_test.lua`
- `fl/status_test.lua`
