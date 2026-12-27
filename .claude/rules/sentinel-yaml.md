---
name: sentinel-yaml-boundary
description: Strict separation between git-tracked sentinel.yaml (behavior & policy) and gitignored .sentinel/config.json (infra/secrets).
paths:
  - "**/sentinel.yaml"
  - "sentinel.yaml"
  - "**/.sentinel/config.json"
---

# sentinel.yaml vs .sentinel/config.json Boundary (M7+/M8/M9)

**`sentinel.yaml`** (git-tracked, shared across team / shipped with flavour init):
- Project identity: `name`, `description`, `version`, `sre_init_version`.
- High-level behavior and policy: `git.sync`, `hotreload`, `flows.defaults.timeout`, `triggers.*`, `outbound.origins`, `editor_exts`.
- **Never** place machine-local or sensitive values here.

**Forbidden in `sentinel.yaml`** (these belong in `.sentinel/config.json` or environment variables):
- `api.port`, `api.*`, `tls.*`
- `log.*`, `logging.*`
- `state.*` (machine-local paths), any passphrase material
- `data_dir`
- Any vault credentials, API tokens, or raw secrets

**Environment always wins** for runtime overrides. `SENTINEL_VAULT_PASSPHRASE` must never appear in any committed file.

See `skills/sre-config/SKILL.md` and `AGENT-REFERENCE.md`.
