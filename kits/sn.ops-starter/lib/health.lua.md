# lib/health.lua

Pure Lua helper module for `sn.ops-starter`.

## Exports

- `classify(status)` — Returns `"healthy"` for HTTP `2xx` status codes, `"degraded"` otherwise.
- `build_record(url, status)` — Returns `{ url, status, state, healthy }`.
