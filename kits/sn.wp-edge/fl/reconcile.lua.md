---
name: reconcile
description: Scheduled reconciliation flow that catches drift when webhooks are missed.
---

## Purpose

Periodically polls the mu-plugin's event replay feed to detect and process any content change events that the webhook handler missed. Acts as a safety net ensuring eventual consistency between WordPress and the local edge content database.

## Dependencies

- **Modules**: `wordpress_client.lua`, `normalize.lua`, `repository.lua`
- **Secrets**: `wp_central_origin`, `wp_central_username`, `wp_central_app_password`
- **Database**: Kit-scoped SQLite via `sn.db.*` (wp_processed_events, wp_sync_checkpoint tables)
- **Endpoint**: `GET /wp-json/sn-wp/v1/events?since_seq=N&limit=100` on wp-central

## Triggers

- Cron: `*/15 * * * *` (every 15 minutes)

## Replay contract

The scheduled and manual paths call `sn.md.wp_events.apply` in sequence order. The shared writer checks gaps and commits a receipt with the replica write. Each confirmed event advances the monotonic cursor. A restart between the receipt and cursor commits skips the already applied mutation.

A malformed page, stalled pagination, gap, unsupported event, failed fetch or write fails the execution. The next scheduled run resumes from the acknowledged sequence. Investigate persistent gaps or unsupported events at the source. Never edit the local cursor by hand.

Inspect `sync_health` for attempts, last successful completion, cursor, next failed sequence and consecutive failed runs. Scheduled replay does not send webhook notifications or invalidate caches. The standalone test runner calls `wp_reconcile`. Runtime cron registration remains every 15 minutes.
