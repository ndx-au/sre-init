# sn.wp-edge

Public-rendering WordPress edge for Sentinel, downstream of `sn.wp-central`.

This kit replicates published WordPress content to a local SQLite database and renders it via Go templates. It receives incremental updates from the mu-plugin webhook system, runs periodic reconciliation to catch missed events, and serves the public-facing website through Sentinel page definitions.

Edge nodes do not talk to WordPress directly for page rendering. All reads come from the local replica. The only upstream communication is content sync (REST API fetches) and webhook ingestion.

## Published pages

Run the full sync flow before opening kit pages. The page sandbox reads the kit database through `ctx.db.query`. Use the named listing page and follow its query-string links. Only published content appears in listings and detail pages.

## Compatibility Matrix

| Surface | Required capability |
| --- | --- |
| Page data | Kit database enabled and page sandbox with `ctx.db.query` |
| Harness | Sentinel with Lua flows, kit modules, ctx.secret and ctx.log |
| Content | WordPress REST API, sn.http, sn.json and sn.time |
| Storage | SQLite via sn.db with ordered table bindings and transactions |
| Events | Cron every 15 minutes, HMAC webhook authentication and the WordPress replay feed |

Run repository tests in a fresh disposable project. They insert sample records and expect an empty store. Live WordPress qualification remains pending.

## Kit Structure

```
sn.wp-edge/
  kit.yaml                         # Kit manifest
  README.md                        # This file
  fl/
    full_sync.lua                  # Initial bulk import of all published content
    full_sync.lua.md
    webhook_ingest.lua             # HMAC-verified incremental content updates
    webhook_ingest.lua.md
    reconcile.lua                  # Scheduled drift detection (missed webhooks)
    reconcile.lua.md
    sync_health.lua                # Operator-facing replica health report
    sync_health.lua.md
    status.lua                     # Lightweight contract status payload
    status.lua.md
    status_test.lua
  md/
    events.lua                     # Ordered event application and acknowledgement
    repository.lua                 # Local SQLite content store (CRUD, schema)
    repository.lua.md
    repository_test.lua
    normalize.lua                  # WP REST API response → canonical row mapper
    normalize.lua.md
    normalize_test.lua
    wordpress_client.lua           # REST API client with Basic auth and pagination
    wordpress_client.lua.md
    wordpress_client_test.lua
    edge_contract.lua              # Edge rendering and replication contract
    edge_contract.lua.md
    edge_contract_test.lua
  pg/
    post.yaml                      # /post/:slug — single post page
    page.yaml                      # /page/:slug — single page
    listing.yaml                   # / — homepage post listing
  tp/
    post.gohtml                      # Go template for single post rendering
    page.gohtml                      # Go template for single page rendering
    listing.gohtml                   # Go template for homepage listing
  pb/
    styles.css                     # Base stylesheet
```

## Modules

### repository.lua (`sn.md.wp_repo`)

Manages the local SQLite schema and all CRUD operations for replicated WordPress content. Tables: `wp_content`, `wp_taxonomy`, `wp_content_taxonomy`, `wp_media`, `wp_slug_history`, `wp_sync_checkpoint`, `wp_processed_events`. Call `sn.md.wp_repo.bootstrap()` before any operations; it is idempotent (`IF NOT EXISTS`).

Key operations: `upsert_content`, `delete_content`, `get_content_by_slug`, `list_content`, `upsert_taxonomy`, `upsert_media`, `set_content_taxonomies`, `get_checkpoint`/`set_checkpoint`, `mark_event_processed`/`is_event_processed`.

Content hashes enable idempotent upserts. Deletes are soft (status set to `deleted`).

### normalize.lua (`sn.md.wp_normalize`)

Transforms WordPress REST API responses into the canonical row format expected by the repository. Functions: `post()`, `page()`, `category()`, `tag()`, `media()`, `event()`, `content_hash()`. Handles rendered field extraction, embedded author/featured media lookup, and safe integer coercion.

The content hash is a concatenation of six mutable fields (`title|content|excerpt|status|slug|modified_gmt`) used for change detection.

### wordpress_client.lua (`sn.md.wp_client`)

REST API client wrapping `sn.http` with Basic auth (application password). Supports paginated fetching of posts, pages, categories, tags, and media. Extracts `X-WP-Total` and `X-WP-TotalPages` headers for bounded pagination.

Also provides `fetch_events(since_seq, limit)` for the mu-plugin event replay endpoint and `status()` for health checks.

### edge_contract.lua (`sn.md.wp_edge`)

Declares the edge rendering and replication contract. Provides `phase0_contract()` and `status_snapshot()` for introspection.

## Flows

### full_sync

**Trigger**: Manual (`POST /fl/sn-wp-edge:full_sync/run`)

Bulk import of all published WordPress content into the local SQLite replica. Syncs in order: categories, tags, media, posts, pages. Uses content hashes for idempotent upserts, so it is safe to re-run. Typically executed once at edge bootstrap, after which `webhook_ingest` and `reconcile` keep state current.

### webhook_ingest

**Trigger**: Webhook (`POST /wh/sn-wp-edge/change`)

Receives HMAC-signed content change notifications from the WordPress mu-plugin. The harness verifies the `X-SN-Signature` header against `wp_webhook_secret` before dispatch. The flow accepts only webhook triggers, deduplicates using `wp_processed_events`, fetches fresh content from the REST API, updates local state, and invalidates affected page caches. Emits `wp.content.changed` events for downstream consumers.

### reconcile

**Trigger**: Cron (`*/15 * * * *`)

Polls the mu-plugin event replay endpoint (`/wp-json/sn-wp/v1/events?since_seq=N`) to catch any content changes missed by webhooks. Uses the same deduplication and processing logic as `webhook_ingest`. Each event needs a stable ID and contiguous positive sequence. The kit commits the content change and receipt together before advancing `last_ack_seq`. If interrupted, a retry advances the cursor without repeating a committed change. Webhooks that arrive ahead of missing work defer to ordered replay.

A failed page, unresolved fetch, gap or unknown event stops replay at the last good cursor. If WordPress returns 404, Edge checks the ordered feed for a later permanent deletion of the same entity. Only this confirmation allows the obsolete update to receive a receipt without changing content. The deletion still applies in order. Check the origin feed and fix the earliest failing event before retrying. The kit retains post tombstones, removes local media records and removes deleted terms with their relationships. It never deletes origin files.

### sync_health

**Trigger**: Manual (`POST /fl/sn-wp-edge:sync_health/run`)

Read-only operator flow that reports replica health: last full sync timestamp, last reconcile timestamp, last acknowledged event sequence, content counts by type and status, and an overall `healthy` flag. A completed full sync and no unresolved replay failure are required for `healthy: true`. Compare `sync.last_reconcile` (attempt) and `sync.last_reconcile_success` (completion). The `failed_seq` and `retries` fields identify the next blocked sequence and consecutive failed runs. Both reset to zero on a successful replay.

### status

**Trigger**: Manual (`POST /fl/sn-wp-edge:status/run`)

Lightweight contract status payload for the edge rendering surface.

## Page Definitions

| Page | Path | Description | Cache |
|------|------|-------------|-------|
| post | `/post/:slug` | Single published post with categories | Yes |
| page | `/page/:slug` | Single published page | Yes |
| listing | `/` | Homepage with recent posts, categories, and post count | Yes |

All page variables call `sn.md.wp_repo.bootstrap()` and query the local SQLite replica. No upstream REST API calls happen during rendering.

## Templates

| Template | Used by | Description |
|----------|---------|-------------|
| `tp/` | post page | Renders title, content, author, date, featured image, categories |
| `tp/` | page page | Renders title and content for static pages |
| `tp/` | listing page | Lists recent posts with title, excerpt, and categories |

Templates are Go HTML templates. The canonical source for templates lives in `sn.wp-preview` on the central harness. Edge nodes receive promoted templates via the dispatch folder (`_data/wp-edge-kit/`) using rsync/SSH or manual copy.

## Required Secrets

All secrets are stored in the Sentinel vault and accessed via `ctx.secret()`.

| Secret | Purpose |
|--------|---------|
| `wp_central_origin` | Base URL of the WordPress instance (e.g., `http://127.0.0.1:8800`) |
| `wp_central_username` | WordPress integration user for REST API access |
| `wp_central_app_password` | Application Password for the integration user |
| `wp_webhook_secret` | HMAC-SHA256 shared secret for webhook signature verification |
| `wp_edge_rsync_ssh_key` | SSH private key for rsync template sync from central (optional) |

## Template Provisioning

Templates are developed in the `sn.wp-preview` kit on the central harness. Once validated against live content previews, they are promoted to the dispatch folder at `_data/wp-edge-kit/` (on the central SRE) using the `promote_templates` flow. Edge nodes then sync from this dispatch folder.

For automated sync, configure `wp_edge_rsync_ssh_key` and set up rsync/SSH to pull `tp/`, `pb/`, and `pg/` directories from the central dispatch folder to the edge kit. For manual workflows, copy the dispatch folder contents directly.

## Bootstrap Procedure

1. **Initialize the SRE**:
   ```bash
   sentinel init ./my-edge --wp-edge
   ```

2. **Configure secrets** in the Sentinel vault:
   ```bash
   sentinel secret set wp_central_origin http://your-central:8800 -p ./my-edge
   sentinel secret set wp_central_username sentinel-sync -p ./my-edge
   sentinel secret set wp_central_app_password --interactive -p ./my-edge
   sentinel secret set wp_webhook_secret --interactive -p ./my-edge
   ```

3. **Run the initial full sync** to hydrate the local replica:
   ```bash
   curl -X POST http://127.0.0.1:8080/fl/sn-wp-edge:full_sync/run
   ```

4. **Enable template sync** from central by either:
   - Configuring rsync/SSH with `wp_edge_rsync_ssh_key`, or
   - Manually copying templates from the central dispatch folder (`_data/wp-edge-kit/`)

5. **Verify** the edge is healthy:
   ```bash
   curl -X POST http://127.0.0.1:8080/fl/sn-wp-edge:sync_health/run
   ```

The reconcile flow runs automatically on a 15-minute cron. Webhook ingestion activates as soon as the central mu-plugin begins delivering events to the registered callback URL.

## Compatibility Notes

| Surface | Requirement | Notes |
|---------|-------------|-------|
| Sentinel runtime | Current harness + SQLite | Edge stores replicated read state locally |
| `sn.wp-central` | Required upstream | Edge cannot operate without a configured central instance |
| `sn-wp` mu-plugin | Required on WordPress | Provides change tracking, event replay, and webhook delivery |
| Webhook secret | Must match central | `sn_wp_webhook_secret` WordPress option and `wp_webhook_secret` vault secret must be identical |

## Test Coverage

- `md/edge_contract_test.lua`
- `md/repository_test.lua`
- `md/normalize_test.lua`
- `md/wordpress_client_test.lua`
- `fl/status_test.lua`
