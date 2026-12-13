# repository.lua — Skill Twin

## Purpose

Shared WordPress content repository module (`sn.md.wp_repo`). Manages the local SQLite schema and CRUD operations for WordPress content replicated from the WordPress REST API. Used by both `sn.wp-preview` and `sn.wp-edge` kits as their local content store.

## API Surface

### Bootstrap

- `sn.md.wp_repo.bootstrap()` — Creates all tables and indexes in a transaction. Idempotent (uses `IF NOT EXISTS`).

### Content CRUD

- `upsert_content(row)` — Idempotent insert/update via `content_hash`. Returns `{changed, action}`.
- `delete_content(content_id)` — Soft-delete (sets `status = 'deleted'`).
- `get_content(id)` — Single content by WordPress ID.
- `get_content_by_slug(post_type, slug)` — Lookup by type + slug.
- `list_content(post_type, opts)` — Paginated listing. `opts: {status, limit, offset}`.
- `content_count(post_type, status)` — Count matching rows.

### Taxonomy CRUD

- `upsert_taxonomy(row)` — Insert or update a category/tag term.
- `get_taxonomy(id)` — Single term by ID.
- `list_taxonomies(taxonomy_type)` — All terms of a type (`"category"` or `"post_tag"`).

### Media CRUD

- `upsert_media(row)` — Insert or update a media attachment.
- `get_media(id)` — Single media by ID.

### Relationships

- `set_content_taxonomies(content_id, entries)` — Replace all taxonomy links for a content item.
- `get_content_taxonomies(content_id)` — Get all taxonomy terms linked to a content item (joined query).
- `record_slug_change(content_id, old_slug, new_slug)` — Append to slug history for redirects.

### Sync State

- `get_checkpoint(key)` / `set_checkpoint(key, value)` — Key-value sync checkpoints (upsert).
- `mark_event_processed(event_id, seq)` — Record processed event for deduplication.
- `is_event_processed(event_id)` — Check if event already handled.

## Table Schema

| Table | Purpose |
|-------|---------|
| `wp_content` | Posts and pages unified, keyed by WordPress post ID |
| `wp_taxonomy` | Categories and tags, keyed by WordPress term ID |
| `wp_content_taxonomy` | Many-to-many join between content and taxonomy |
| `wp_media` | Attachment metadata including source and public URLs |
| `wp_slug_history` | Slug change log for redirect generation |
| `wp_sync_checkpoint` | Key-value store for replication cursors |
| `wp_processed_events` | Deduplication ledger for processed sync events |

### Indexes

- `wp_content`: `(post_type, status)`, `slug`, `modified_gmt`
- `wp_taxonomy`: `(taxonomy, slug)`
- `wp_slug_history`: `(old_slug)`

## Dependencies

- `sn.db.exec`, `sn.db.query`, `sn.db.query_one`, `sn.db.transaction` — Kit-scoped SQLite
- `sn.time.now()` — RFC3339 timestamps for `synced_at` fields

## Key Decisions

- **content_hash idempotency**: `upsert_content` skips writes when the hash matches, avoiding unnecessary writes during re-syncs.
- **Soft delete**: `delete_content` sets status to `'deleted'` rather than removing the row, preserving history and enabling undo.
- **ON CONFLICT for checkpoints**: Uses SQLite upsert syntax for atomic checkpoint updates.
- **INSERT OR IGNORE for events**: Dedupe ledger silently ignores duplicate event IDs.

## Gotchas

- `bootstrap()` must be called before any other operations. Flows should call it in `setup()`.
- The `content_hash` field is caller-provided; this module does not compute hashes.
- `set_content_taxonomies` deletes all existing links before re-inserting — always pass the complete set.
- `list_content` defaults to `status="publish"`, `limit=20`, `offset=0` when opts are omitted.

## Recent Changes

- 2026-03-16: Initial creation — full schema, CRUD, sync state, and query helpers.

- Bind SQL placeholders with a single ordered parameter table for all three database methods. Keep both installed copies and repository tests identical.

Inside a larger transaction use replace_content_taxonomies to avoid nested transactions. Upsert compares status as well as hash so restoration after trash or deletion works even with unchanged content.
