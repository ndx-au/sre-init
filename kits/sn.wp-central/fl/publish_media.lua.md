# publish_media.lua

## Purpose

Publishes WordPress media assets to a shared public storage bucket using the Sentinel storage API (`sn.st.put`). Each asset is stored with an immutable, content-addressed key so duplicate publishes are safe and cached aggressively.

## Key Format

```
wp/{site_id}/media/{attachment_id}/{content_hash}.{ext}
```

- `site_id` — from `wp_site_id` secret (defaults to `"default"`)
- `attachment_id` — WordPress attachment post ID
- `content_hash` — HMAC-SHA256 fingerprint of the binary content
- `ext` — derived from mime type or URL extension

## Dependencies

| Secret | Purpose |
|--------|---------|
| `wp_media_storage_point` | **Required.** Storage point stub or ID for `sn.st.put` |
| `wp_site_id` | Site identifier in the key namespace (default: `"default"`) |
| `wp_central_username` | WordPress username for Basic auth download |
| `wp_central_app_password` | WordPress application password for Basic auth download |

APIs used: `sn.st.put`, `sn.st.resolve`, `sn.http.get`, `sn.crypto.hmac_sha256`, `ctx.secret`, `ctx.log`.

## Triggers

Invoked by other flows or events when WordPress media changes are detected. No direct cron/webhook trigger defined — designed to be called as part of a sync pipeline.

## Key Decisions

- **Content-addressed keys**: The object key includes a hash of the file content, making each version immutable. Changed content produces a new key; unchanged content deduplicates automatically.
- **`if_absent` conditional writes**: `sn.st.put` is called with `if_absent = true`, so concurrent publishes of the same asset are safe — second write is a no-op.
- **Cache-Control: immutable**: Since the key is content-addressed, the asset at a given key never changes. One-year max-age with immutable directive.
- **Base64 auth in sandbox**: The Lua sandbox has no FFI or OS libs, so base64 encoding is done with a pure-Lua implementation (same pattern as `sn.wp-preview/md/wordpress_client.lua`).

## Gotchas

- `wp_media_storage_point` must be configured before first use or the flow errors immediately.
- Large media files (video) may hit the 60-second download timeout.
- The HMAC key `"sn-wp-media-hash"` is fixed — it's a fingerprint, not a security mechanism.
- Returns `existed = true` when the asset was already published (dedup hit).

## Recent Changes

- 2026-03-16: Initial creation. Content-addressed media publication with conditional writes.

The standalone loader exposes the returned table as `wp_publish_media` to tests. No filesystem module loader is needed.
