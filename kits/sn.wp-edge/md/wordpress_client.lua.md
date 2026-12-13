# wordpress_client Module Skill

## Purpose

WordPress REST API client wrapping `sn.http` with Basic auth (app-password), WP pagination header extraction, and preview/autosave fetching. Used by `sn.wp-preview` to pull draft content live from the WordPress instance managed by `sn.wp-central`.

## Main API

- `sn.md.wp_client.new(opts)` -- returns a client instance
  - `opts.base_url` -- WordPress origin (e.g. `http://127.0.0.1:8800`)
  - `opts.username` -- from vault via `ctx.secret("wp_central_username")`
  - `opts.app_password` -- from vault via `ctx.secret("wp_central_app_password")`

### Client Methods

All methods return `{ok=true, data=...}` or `{ok=false, err=...}`.

| Method | Endpoint | Notes |
|--------|----------|-------|
| `client:fetch_posts(opts)` | `/wp-json/wp/v2/posts` | Paginated; opts: page, per_page, status, after |
| `client:fetch_pages(opts)` | `/wp-json/wp/v2/pages` | Same pagination opts |
| `client:fetch_categories(opts)` | `/wp-json/wp/v2/categories` | page, per_page |
| `client:fetch_tags(opts)` | `/wp-json/wp/v2/tags` | page, per_page |
| `client:fetch_media(opts)` | `/wp-json/wp/v2/media` | page, per_page |
| `client:fetch_post(id)` | `/wp-json/wp/v2/posts/{id}` | Single item |
| `client:fetch_page(id)` | `/wp-json/wp/v2/pages/{id}` | Single item |
| `client:fetch_media_item(id)` | `/wp-json/wp/v2/media/{id}` | Single item |
| `client:fetch_preview(post_id)` | autosaves then draft fallback | Returns `source="autosave"` or `source="draft"` |
| `client:fetch_events(since_seq, limit)` | `/wp-json/sn-wp/v1/events` | Custom mu-plugin endpoint |
| `client:status()` | `/wp-json/sn-wp/v1/status` | Health check |

## Authentication

Basic auth with `username:app_password` base64-encoded in the `Authorization` header. Base64 is implemented in pure Lua since the sandbox has no FFI or OS libraries.

## Pagination

Successful paginated responses include `total` and `total_pages` fields extracted from WordPress `X-WP-Total` and `X-WP-TotalPages` response headers.

## Preview Fetch Logic

`fetch_preview(post_id)` tries two strategies in order:
1. `GET /wp-json/wp/v2/posts/{id}/autosaves?per_page=1` -- latest autosave
2. `GET /wp-json/wp/v2/posts/{id}?context=edit` -- draft with raw content (requires `edit_posts` capability)

The response includes a `source` field indicating which strategy succeeded.

## Dependencies

- `sn.http.get` -- HTTP client from harness
- `sn.json.dec` -- JSON decoder from harness
- WordPress instance with application passwords enabled
- `sn-wp` mu-plugin installed for `/sn-wp/v1/events` and `/sn-wp/v1/status` endpoints

## Gotchas

- Base64 encoder is pure Lua; handles padding correctly but is not optimized for large payloads (fine for auth headers)
- Query params are sorted alphabetically for deterministic URL construction
- All errors return `ok=false` with an `err` string -- callers should always check `ok` first
- The `context=edit` fallback in `fetch_preview` requires the authenticated user to have `edit_posts` capability

fetch_term(id, tag) retrieves a single authenticated tag when tag is true, or a category otherwise.
