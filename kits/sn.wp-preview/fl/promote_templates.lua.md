---
name: promote_templates
description: Promotes Go templates and static assets from wp-preview kit to the edge dispatch folder.
---

## Purpose

Copies renderable assets (tp/, pb/, pg/) from the sn.wp-preview kit to the dispatch folder at `_data/wp-edge-kit/`. Edge nodes sync from this folder via rsync/SSH, not from the preview kit directly. This is the release gate between template development and production deployment.

## Dependencies

- **Runtime**: Requires future `sn.fs.copy` or `sn.exec` API for automated file copy. Currently returns manual instructions.

## Triggers

- Manual: `POST /fl/sn-wp-preview:promote_templates/run`

## Key Decisions

- Currently a placeholder that returns instructions for manual promotion
- Will be automated when the runtime adds filesystem copy capabilities
- Promotes only renderable surface (tp, pb, pg) — no Lua or kit.yaml

## Recent Changes

- 2026-03-16: Created as placeholder with manual instructions

The standalone suite calls `wp_promote_templates`, an alias for this flow’s `main` during test discovery.
All four lifecycle hooks are present. Setup and cleanup are empty and failed propagates runtime errors.

Copy directory contents with `cp -R source/.` into each dispatch directory to avoid nesting assets on repeat promotion. Stop on a failed copy.
