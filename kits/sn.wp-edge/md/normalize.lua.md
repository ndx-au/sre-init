# normalize Module Skill

## Purpose

Transforms WordPress REST API responses into the canonical content model used by the repository layer. Maps WordPress's nested JSON structure (rendered fields, _embedded objects) to the flat row format expected by `repository.lua`.

## Main API

| Function | Input | Output |
|----------|-------|--------|
| `sn.md.wp_normalize.post(wp_post)` | WP REST post object | Canonical row with `post_type="post"` |
| `sn.md.wp_normalize.page(wp_page)` | WP REST page object | Canonical row with `post_type="page"` |
| `sn.md.wp_normalize.category(wp_cat)` | WP REST category | `{id, taxonomy="category", slug, name, description, parent_id, count}` |
| `sn.md.wp_normalize.tag(wp_tag)` | WP REST tag | `{id, taxonomy="tag", slug, name, description, parent_id=0, count}` |
| `sn.md.wp_normalize.media(wp_media)` | WP REST media | `{id, slug, title, alt_text, caption, mime_type, source_url, public_url, width, height}` |
| `sn.md.wp_normalize.event(wp_event)` | Mu-plugin event payload | `{action, post_id, post_type, status, timestamp, source, payload}` |
| `sn.md.wp_normalize.content_hash(row)` | Normalized row | Deterministic string fingerprint |
| `sn.md.wp_normalize.rendered(field)` | WP rendered field | String value or `""` |
| `sn.md.wp_normalize.safe_int(val, default)` | Any value | Integer or default |

## Field Mappings

### Post/Page

| WordPress field | Canonical field | Transform |
|----------------|-----------------|-----------|
| `id` | `id` | `safe_int` |
| `type` | `post_type` | Overridden by caller ("post" or "page") |
| `slug` | `slug` | Pass-through |
| `title.rendered` | `title` | `rendered()` |
| `content.rendered` | `content` | `rendered()` |
| `excerpt.rendered` | `excerpt` | `rendered()` |
| `status` | `status` | Pass-through |
| `author` | `author_id` | `safe_int` |
| `_embedded.author[1].name` | `author_name` | Embedded lookup, default `""` |
| `date_gmt` | `date_gmt` | Pass-through |
| `modified_gmt` | `modified_gmt` | Pass-through |
| `featured_media` | `featured_media_id` | `safe_int` |
| `_embedded["wp:featuredmedia"][1].source_url` | `featured_media_url` | Embedded lookup, default `""` |
| `parent` | `parent_id` | `safe_int` |
| `menu_order` | `menu_order` | `safe_int` |
| `meta` | `meta_json` | `sn.json.enc` if available, else `"{}"` |
| `categories` | `categories` | Array of ints |
| `tags` | `tags` | Array of ints |

### Media

- `media_details.width` and `media_details.height` extracted as integers
- `public_url` always `""` (filled later by central publication pipeline)

### Taxonomy

- Tags always have `parent_id = 0` (WordPress tags are flat)
- Categories preserve `parent` as `parent_id`

## Content Hash Strategy

The content hash is a concatenation of six mutable fields separated by `|`:

```
title | content | excerpt | status | slug | modified_gmt
```

This is not a cryptographic hash; it is used for equality comparison in the repository's upsert logic. If any of these fields change, the hash changes, triggering a row update. Non-mutable fields (id, author_id, date_gmt) are excluded because they do not change after creation.

## Dependencies

- `sn` global (harness setup)
- `sn.json.enc` (optional, for meta serialization; gracefully degrades to `"{}"`)

## Gotchas

- WordPress `_embedded` requires `?_embed` query param on the REST request. If absent, `author_name` and `featured_media_url` will be empty strings.
- The `rendered` helper only checks for `.rendered` key; raw content from draft posts may not have this field populated.
- Tags ignore the `parent` field from WordPress even if present, always returning `parent_id = 0`.

## Recent Changes

- 2026-03-16: Initial creation with post, page, category, tag, media, and event normalization.
