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

## Key Decisions

- **Cursor-based pagination**: Uses `last_ack_seq` checkpoint to resume from where it left off. Only fetches events newer than the last acknowledged sequence number.
- **Deduplication reuse**: Checks `wp_processed_events` table before processing, same as webhook_ingest. Events already handled by webhooks are cheaply skipped.
- **Shared event processing**: Uses identical `process_event` logic as webhook_ingest (duplicated rather than shared module, since flows are sandboxed independently).
- **Per-page cursor update**: The replay cursor is committed after each page of events, so partial failures don't cause full re-processing on the next run.
- **Silent when idle**: Only logs when events are actually processed, avoiding log noise on quiet sites.

## Gotchas

- **Depends on mu-plugin events endpoint**: If the sn-wp mu-plugin is not installed or the events endpoint returns errors, reconciliation silently breaks (logged but no retry).
- **Event ordering**: Events are processed in sequence order. If the mu-plugin returns events out of order, the cursor may advance past unprocessed events.
- **No cache invalidation**: Unlike webhook_ingest, reconcile does not invalidate caches. This is intentional — by the time reconcile runs, the cache TTL has likely already expired for stale entries.
- **Client construction per fetch**: For post/media fetches within process_event, a new client is constructed each time. This is acceptable for the low volume of missed events.

## Recent Changes

- 2026-03-16: Initial creation for sn.wp-edge kit.

- Register the trigger in the live harness. Standalone test loading lacks the trigger constructor. Trash updates bind both values as one ordered table.

The standalone suite calls `wp_reconcile`, an alias for this flow’s `main` during test discovery.
All four lifecycle hooks are present. Setup and cleanup are empty and failed propagates runtime errors.
Load absent kit modules through the runtime module loader before use.
