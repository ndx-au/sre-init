# fl/health_check.lua

M7 flow that probes a target HTTP endpoint, records the result in SQLite, and emits `kf.sn.ops-starter.health_degraded` when the endpoint is unhealthy.

## Input

- `url` (string, optional): Target URL to probe (defaults to `https://status.example.com/health`).
- `secret_name` (string, optional): Vault secret name attached via opaque `sn.secret.ref`.

## Output

- `{ ok, url, status, state }`
