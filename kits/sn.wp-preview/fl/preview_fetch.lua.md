---
name: preview_fetch
description: Fetches draft or published content from WordPress for preview rendering.
---

## Purpose

Serves the preview endpoint. When a WordPress editor clicks Preview, this flow fetches the latest draft/autosave and returns it normalized for Go template rendering. For non-preview requests, checks local DB first then falls back to REST API.

## Dependencies

- **Modules**: `wordpress_client.lua`, `normalize.lua`, `repository.lua`
- **Secrets**: `wp_central_origin`, `wp_central_username`, `wp_central_app_password`

## Triggers

- Called from preview page definition via flow invocation
- Manual: `POST /fl/sn-wp-preview:preview_fetch/run`

## Key Decisions

- Preview requests always hit the REST API (no cache, always fresh)
- Non-preview requests try local DB first for performance
- Falls back to published version if draft fetch fails (graceful degradation)
- Adds `is_preview` and `preview_notice` fields to output for template rendering

## Gotchas

- Draft/autosave fetch requires `edit_posts` capability on the WordPress side
- The WordPress application password must belong to a user with editor or admin role
- Post ID comes from query params (`?p={id}`) passed through the page definition

The standalone suite calls `wp_preview_fetch`, an alias for this flow’s `main` during test discovery.
All four lifecycle hooks are present. Setup and cleanup are empty and failed propagates runtime errors.
Load absent kit modules through the runtime module loader before use.
