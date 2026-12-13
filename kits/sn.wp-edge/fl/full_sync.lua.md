---
name: full_sync
description: Operator-triggered full import of published WordPress content into local SQLite on edge nodes.
---

## Purpose

Hydrates the local content database from the WordPress REST API managed by sn.wp-central. Imports all published posts, pages, categories, tags, and media references. Safe to re-run — uses content hashes for idempotent upserts. Identical to the wp-preview full_sync but runs on edge nodes for public-facing content delivery.

## Dependencies

- **Modules**: `wordpress_client.lua`, `normalize.lua`, `repository.lua`
- **Secrets**: `wp_central_origin`, `wp_central_username`, `wp_central_app_password`
- **Database**: Kit-scoped SQLite via `sn.db.*`

## Triggers

- Manual: `POST /fl/sn-wp-edge:full_sync/run`
- Can be wired to a cron for periodic re-sync

## Key Decisions

- Taxonomies sync before content because content rows reference taxonomy IDs
- Media syncs before content because posts may reference featured media
- Content hash comparison means re-running import only writes rows that actually changed
- Pagination uses WordPress `X-WP-TotalPages` for bounded iteration
- Partial failures log errors but continue syncing remaining entity types

## Gotchas

- WordPress REST API returns max 100 items per page
- Draft content is NOT synced — only `status=publish`
- The `_embedded` parameter must be included in fetch requests to get author names and featured media URLs in a single round trip
- On edge nodes, this flow is typically run once at bootstrap and then the webhook_ingest + reconcile flows keep state current

## Recent Changes

- 2026-03-16: Initial creation for sn.wp-edge kit, adapted from sn.wp-preview.

The standalone suite calls `wp_full_sync`, an alias for this flow’s `main` during test discovery.
All four lifecycle hooks are present. Setup and cleanup are empty and failed propagates runtime errors.
Load absent kit modules through the runtime module loader before use.
