# sync_health.lua

## Purpose

Operator-facing read-only flow that reports the health and sync status of the edge replica. Returns checkpoint timestamps, content counts by type/status, and an overall healthy flag. Does not modify any state.

## Dependencies

- `sn.md.wp_repo` module — must be loaded and bootstrapped before use
- Checkpoint keys: `full_sync_last_success`, `reconcile_last_run`, `last_ack_seq`
- Content types queried: `post`, `page` with statuses `publish`, `draft`, `deleted`

## Triggers

- Manual invocation: `POST /fl/sn-wp-edge:sync-health/run`
- Can be wired to cron for periodic health reporting

## Output Shape

```json
{
  "ok": true,
  "sync": {
    "last_full_sync": "2026-03-16T12:00:00Z",
    "last_reconcile": "2026-03-16T12:05:00Z",
    "last_ack_seq": 42
  },
  "content": {
    "posts": 150,
    "pages": 12,
    "drafts": 3,
    "deleted": 1
  },
  "healthy": true
}
```

The `healthy` flag is `true` when at least one full sync has completed (`last_full_sync ~= "never"`).

## Gotchas

- Returns `"never"` strings for timestamps if no sync has ever run — consumers should handle this.
- `last_ack_seq` is coerced to number (defaults to 0 if missing).

## Recent Changes

- 2026-03-16: Initial creation — operator health surface for edge replica.

The standalone suite calls `wp_sync_health`, an alias for this flow’s `main` during test discovery.
All four lifecycle hooks are present. Setup and cleanup are empty and failed propagates runtime errors.
Load absent kit modules through the runtime module loader before use.
