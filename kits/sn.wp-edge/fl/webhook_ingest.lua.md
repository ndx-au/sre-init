---
name: webhook_ingest
description: HMAC-verified webhook handler for WordPress content change events from wp-central.
---

## Purpose

Receives and processes HMAC-signed webhook notifications from the WordPress mu-plugin (via sn.wp-central). When content changes in WordPress, the mu-plugin POSTs a signed event to edge nodes. This flow verifies the signature, deduplicates events, fetches fresh content from the REST API, updates local state, and invalidates affected caches.

## Dependencies

- **Modules**: `wordpress_client.lua`, `normalize.lua`, `repository.lua`
- **Secrets**: `wp_webhook_secret` (HMAC key), `wp_central_origin`, `wp_central_username`, `wp_central_app_password`
- **Database**: Kit-scoped SQLite via `sn.db.*` (wp_content, wp_processed_events, wp_sync_checkpoint tables)
- **Crypto**: `sn.crypto.hmac_sha256` for signature verification

## Triggers

- Webhook: `POST /wh/sn-wp-edge/change`

## Key Decisions

- **Deduplicate before processing**: Checks `wp_processed_events` table before doing any work, so replayed webhooks are cheap no-ops.
- **Commit-before-invalidate ordering**: Database writes complete before cache invalidation fires, preventing stale reads from cache misses.
- **Soft delete strategy**: `post_trashed` sets status locally without fetching; `post_deleted` uses `wp_repo.delete_content` which marks status as `deleted` rather than removing the row.
- **Fetch-on-change**: For publish/update events, the flow fetches the latest version from the REST API rather than trusting the webhook payload, ensuring consistency.
- **Replay cursor**: The shared events module rejects gaps. Only successful contiguous events advance the cursor. A failed or out-of-order delivery returns REPLAY_REQUIRED for subsequent scheduled recovery.

## Gotchas

- **Signature must match exactly**: The HMAC comparison is strict equality. The `x-sn-signature` header must contain the hex-encoded HMAC-SHA256 of the raw body.
- **Body must be raw**: The signature is computed over the raw request body string, not a re-serialized version. `ctx.req.body` provides this.
- **Term fetch**: The authenticated WordPress client selects the collection from the event taxonomy.
- **Cache invalidation is path-based**: Only invalidates URL paths derived from entity type and slug. Listing pages (e.g., `/blog`) should be invalidated by the home path `/`.
- **Event emission**: Emits `wp.content.changed` after processing so other flows (e.g., search indexing, SSR prerender) can react.

## Recent Changes

- 2026-03-16: Initial creation for sn.wp-edge kit.

- Register the trigger in the live harness. Standalone test loading lacks the trigger constructor. Trash updates bind both values as one ordered table.

The standalone suite calls `wp_webhook_ingest`, an alias for this flow’s `main` during test discovery.
All four lifecycle hooks are present. Setup and cleanup are empty and failed propagates runtime errors.
Load absent kit modules through the runtime module loader before use.
