---
name: sn-backups
description: Manage harness backup plans via /bk/plans. Use for schedules, storage_point_id, storage_stub, and manual runs.
paths:
  - "**"
  - ".env"
  - "LOCAL.md"
  - "**/backup*"
---


# sn-backups — harness backup API

## Plans

- `GET /bk/plans` — list
- `POST /bk/plans` — create (body includes plan fields)
- `POST /bk/plans/{id}/run` — run now

## Storage binding

Prefer `storage_point_id` (UUID from `POST /st` or `GET /st`).

Alternatively set `storage_stub` (e.g. `"b2"`) on create/update; harness resolves stub → id.

Plans with remote upload need a non-empty `storage_point_id` after resolution.

## Doctor

`sentinel sre doctor` warns when live plans lack `storage_point_id`.

See harness `docs/01-API-REFERENCE.md` backup section.
