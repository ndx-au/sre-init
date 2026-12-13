# sn.wp-preview

WordPress WYSIWYG preview rendering for the central harness.

This kit runs alongside `sn.wp-central` on the central harness and provides two functions:

1. **Preview rendering** -- when editors click Preview in WordPress, the mu-plugin redirects to this kit's preview page, which fetches the latest draft/autosave from the REST API and renders it through the same Go templates used for public rendering.

2. **Template source of truth** -- the canonical Go templates, page definitions, and static assets for the public rendering surface live here. Once validated, they are promoted to the dispatch folder at `_data/wp-edge-kit/` for edge node consumption.

## Published pages

Run the full sync flow before opening kit pages. The page sandbox reads the kit database through `ctx.db.query`. Use the named listing page and follow its query-string links. Only published content appears in listings and detail pages.

## Compatibility Matrix

| Surface | Required capability |
| --- | --- |
| Page data | Kit database enabled and page sandbox with `ctx.db.query` |
| Harness | Sentinel with Lua flows, kit modules, ctx.secret and ctx.log |
| Content | WordPress REST API, sn.http, sn.json and sn.time |
| Storage | SQLite via sn.db with ordered table bindings and transactions |
| Preview | Live draft access and manual dispatch of tp, pb and pg assets |

Run repository tests in a fresh disposable project. They insert sample records and expect an empty store. Live WordPress qualification remains pending.

## Kit Structure

```
sn.wp-preview/
  kit.yaml                         # Kit manifest
  README.md                        # This file
  fl/
    full_sync.lua                  # Bulk import of published content for local preview
    full_sync.lua.md
    preview_fetch.lua              # Draft/autosave fetcher for preview rendering
    preview_fetch.lua.md
    promote_templates.lua          # Promotes templates to edge dispatch folder
    promote_templates.lua.md
    status.lua                     # Lightweight contract status payload
    status.lua.md
    status_test.lua
  md/
    repository.lua                 # Local SQLite content store (shared design with wp-edge)
    repository.lua.md
    repository_test.lua
    normalize.lua                  # WP REST API response to canonical row mapper
    normalize.lua.md
    normalize_test.lua
    wordpress_client.lua           # REST API client with Basic auth, pagination, preview fetch
    wordpress_client.lua.md
    wordpress_client_test.lua
    preview_contract.lua           # Preview rendering and template source contract
    preview_contract.lua.md
    preview_contract_test.lua
  pg/
    preview.yaml                   # /preview — draft/autosave preview endpoint
    post.yaml                      # /post/:slug — single post page
    page.yaml                      # /page/:slug — single page
    listing.yaml                   # / — homepage post listing
  tp/
    preview.gohtml                   # Go template for preview rendering (with draft notice)
    post.gohtml                      # Go template for single post
    page.gohtml                      # Go template for single page
    listing.gohtml                   # Go template for homepage listing
  pb/
    styles.css                     # Base stylesheet
```

## Modules

### repository.lua (`sn.md.wp_repo`)

Same content repository design as `sn.wp-edge`. Manages local SQLite tables for cached published content used by the listing, post, and page views. Call `sn.md.wp_repo.bootstrap()` before any operations.

### normalize.lua (`sn.md.wp_normalize`)

Transforms WordPress REST API responses into the canonical row format. Functions: `post()`, `page()`, `category()`, `tag()`, `media()`, `content_hash()`. Shared design with `sn.wp-edge`.

### wordpress_client.lua (`sn.md.wp_client`)

REST API client with Basic auth. In addition to the standard paginated fetch methods shared with `sn.wp-edge`, this client provides `fetch_preview(post_id)` which tries two strategies:

1. Fetch the latest autosave (`/wp-json/wp/v2/posts/{id}/autosaves?per_page=1`)
2. Fall back to draft with edit context (`/wp-json/wp/v2/posts/{id}?context=edit`)

The response includes a `source` field (`"autosave"` or `"draft"`) indicating which strategy succeeded.

### preview_contract.lua (`sn.md.wp_preview`)

Declares the preview rendering and template source contract. Provides `phase0_contract()` and `status_snapshot()`. Key guarantees: preview is the canonical template source, edge consumes via dispatch folder, drafts are always fetched live (no page cache).

## Flows

### full_sync

**Trigger**: Manual (`POST /fl/sn-wp-preview:full_sync/run`)

Bulk import of all published content into the local SQLite cache. Used to populate the listing, post, and page views with published content alongside the preview surface. Same design as `sn.wp-edge`'s full_sync: idempotent upserts via content hashes, ordered sync (taxonomies, media, then content).

### preview_fetch

**Trigger**: Called from the preview page definition

Fetches draft or published content from WordPress for preview rendering. When the `preview=true` query parameter is present, always hits the REST API for fresh draft/autosave content. For non-preview requests, checks the local database first and falls back to the REST API. Adds `is_preview` and `preview_notice` fields to the template context.

### promote_templates

**Trigger**: Manual (`POST /fl/sn-wp-preview:promote_templates/run`)

Promotes renderable assets (`tp/`, `pb/`, `pg/` directories) from this kit to the dispatch folder at `_data/wp-edge-kit/`. Edge nodes sync from the dispatch folder, not from the preview kit directly. This is the release gate between template development and production deployment.

Currently a placeholder that returns manual promotion instructions. Will be automated when the runtime adds filesystem copy capabilities.

### status

**Trigger**: Manual (`POST /fl/sn-wp-preview:status/run`)

Lightweight contract status payload for the preview rendering surface.

## Page Definitions

| Page | Path | Description | Cache |
|------|------|-------------|-------|
| preview | `/preview` | Draft/autosave preview (query params: `p`, `preview`, `nonce`) | No |
| post | `/post/:slug` | Single published post with categories | Yes |
| page | `/page/:slug` | Single published page | Yes |
| listing | `/` | Homepage with recent posts and categories | Yes |

The preview page is accessed at `/kt/sn/wp-preview/pg/preview?p={post_id}&preview=true&nonce={nonce}`. The mu-plugin constructs this URL automatically when editors click Preview in WordPress.

## Templates

| Template | Used by | Description |
|----------|---------|-------------|
| `tp/` | preview page | Renders draft content with a preview notice banner |
| `tp/` | post page | Renders published post with title, content, author, date |
| `tp/` | page page | Renders published page content |
| `tp/` | listing page | Lists recent posts with excerpts |

### Template Development Workflow

1. Edit templates in this kit (`tp/`, `pb/`, `pg/`)
2. Preview changes using the preview page against live WordPress drafts
3. Test published content rendering via the post, page, and listing views
4. When satisfied, run `promote_templates` and follow its manual instructions to copy to `_data/wp-edge-kit/`
5. Edge nodes sync from the dispatch folder via rsync/SSH or manual copy

This workflow ensures templates are validated against real content before they reach production edge nodes.

## Required Secrets

| Secret | Purpose |
|--------|---------|
| `wp_central_origin` | Base URL of the WordPress instance (e.g., `http://127.0.0.1:8800`) |
| `wp_central_username` | WordPress integration user (must have `edit_posts` capability for preview) |
| `wp_central_app_password` | Application Password for the integration user |

## WordPress Preview Button Integration

The `sn-wp` mu-plugin rewrites the WordPress Preview button URL using the `sn_wp_preview_url` option. When configured:

1. The editor clicks Preview in WordPress
2. The mu-plugin rewrites the preview link to: `{sn_wp_preview_url}/kt/sn/wp-preview/pg/preview?p={post_id}&preview=true&nonce={nonce}`
3. The preview page fetches the latest draft/autosave via the REST API
4. The content is rendered through the same templates used for public rendering

To configure, set the `sn_wp_preview_url` WordPress option to the base URL of the central harness (e.g., `http://127.0.0.1:8080`). This can be set via WP-CLI:

```bash
wp option update sn_wp_preview_url http://127.0.0.1:8080
```

The integration user must have at least `edit_posts` capability to fetch autosaves and draft content.

## Compatibility Notes

| Surface | Requirement | Notes |
|---------|-------------|-------|
| Sentinel runtime | Current harness + SQLite | Preview runs on the central harness |
| `sn.wp-central` | Required upstream | Preview fetches content from WordPress managed by central |
| `sn.wp-edge` | Downstream consumer | Edge receives templates from this kit's dispatch folder |
| `sn_wp_preview_url` | WordPress option | Must be set to link the WordPress Preview button to this kit |
| Integration user | `edit_posts` capability | Required for draft/autosave REST API access |

## Test Coverage

- `md/preview_contract_test.lua`
- `md/repository_test.lua`
- `md/normalize_test.lua`
- `md/wordpress_client_test.lua`
- `fl/status_test.lua`
