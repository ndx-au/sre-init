---
name: sre-config
description: >
  Configuring Git-tracked sentinel.yaml vs. gitignored .sentinel/ runtime state,
  outbound.origins allowlists, exports.flows, and Server vs. Companion config
  boundaries. Activate when editing sentinel.yaml or harness configuration.
paths:
  - "sentinel.yaml"
  - ".sentinel/**"
  - "**/kit.yaml"
---

# Sentinel SRE Configuration Boundaries

## Git-Tracked `sentinel.yaml` vs. Gitignored `.sentinel/`

Keep portable project declarations in `sentinel.yaml` (committed to Git) and
machine-local runtime state in `.sentinel/` (always gitignored).

### `sentinel.yaml` (Git-Tracked)

```yaml
version: 1
sre_init_version: "2.0.0"
flavour: server-ops        # bare | companion | server-ops | fcms
name: my-sre
description: Operations automation SRE
outbound:
  origins:
    - "https://api.example.com"
exports:
  flows:
    - "sn.ops-starter/health-check"
```

- **`outbound.origins`**: Explicit HTTPS origin allowlist (optional path prefix)
  enforced by `sn.http` and `sn.secret.ref`. Default is deny-all.
- **`exports.flows`**: Flows explicitly exported for remote invocation over
  NDX-IP mesh (`/ops/v1/*`, Server only).

### `.sentinel/` (Machine-Local, Never Committed)

| File | Purpose |
| --- | --- |
| `.sentinel/config.json` | Host-local harness bind, ports, and runtime settings |
| `.sentinel/state.db` | Execution state and history |
| `.sentinel/control.db` | Control v2 durable operations, proposals, and idempotency |
| `.sentinel/vault.db` | Encrypted vault secrets |
| `.sentinel/clients.json` | Companion scoped client principal tokens (SHA-256 digests) |
| `.sentinel/cms.db` | Derived File CMS cache (Server) |
| `.sentinel/data/<ns>.<name>.db` | Kit SQLite database |

Never commit `.sentinel/` or plaintext secrets to Git.

## Server vs. Companion Forbidden Config Keys

Sentinel Companion (`snlite`) enforces strict compile-time and startup guards:

- **Forbidden on Companion (`snlite`):** `mesh`, `docker`, `ccms`, `dashboard`,
  and Server `mcp` configuration keys are rejected before listen/lock
  acquisition.
- **Bind restrictions on Companion:** Only literal loopback (`127.0.0.1` /
  `[::1]`) or a private `0600` Unix socket is allowed. Wildcard binds
  (`0.0.0.0`, `::`) are rejected before lock acquisition.
- **Edition safety on init:** `snlite` allows flavours with `edition: companion`
  or `edition: both` and fails closed on `edition: server` before writing any
  files. Sentinel Server allows `server`, `both`, and `companion`.
