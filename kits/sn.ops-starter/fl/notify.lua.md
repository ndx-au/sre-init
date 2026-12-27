# fl/notify.lua

M7 event handler subscribed to `kf.sn.ops-starter.health_degraded`. Records alert details in the kit's SQLite `health_alerts` table.

## Input

- `url` (string): Target endpoint URL.
- `status` (number): Observed HTTP status code.
- `state` (string): Health state (e.g. `"degraded"`).

## Output

- `{ recorded, url, status, state }`
