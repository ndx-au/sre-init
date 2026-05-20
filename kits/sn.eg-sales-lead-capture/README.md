# sn.eg-sales-lead-capture

Wave 1 sales example kit derived from n8n-style lead capture automation.

## What It Demonstrates

- public-facing form capture into a Sentinel kit
- kit-scoped SQLite persistence for lead records
- deterministic lead scoring and qualification
- JSON status endpoint for challenger-driven regression

## Source Pattern

- n8n category reference: lead capture / CRM sync workflows

## Routes

- `/kt/sn/eg-sales-lead-capture/`
- `/wh/sales-leads/status`

## Included Components

- `md/leads.lua`: lead scoring, tiering, persistence, and status rollups.
- `fl/capture_submit.lua`: form-driven lead intake flow.
- `fl/status.lua`: JSON status flow for challengers and dashboards.

## Skill Twins

- `md/leads.lua.md`
- `fl/capture_submit.lua.md`
- `fl/status.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Kit SQLite enabled | Stores lead state locally for deterministic testing |
| `sn.db` | Required | Used for deduped lead updates and status summaries |

## Test Coverage

- `md/leads_test.lua`
- `fl/capture_submit_test.lua`
- `fl/status_test.lua`
