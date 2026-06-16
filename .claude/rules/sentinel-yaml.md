---
name: sentinel-yaml-boundary
description: Strict separation between git-tracked sentinel.yaml (behavior) and gitignored .sentinel/config.json (infra/secrets).
paths:
  - "**/sentinel.yaml"
  - "sentinel.yaml"
  - "**/.sentinel/config.json"
---

# sentinel.yaml vs .sentinel/config.json Boundary

**sentinel.yaml** (git, shared across team / shipped with init):
- Project identity: `name`, `description`, `version`, `sre_init_version`.
- High-level behavior: `git.sync`, `hotreload`, `flows.defaults.timeout`, `triggers.*`, `editor_exts`.
- **Never** place machine-local or sensitive values here.

**Forbidden in sentinel.yaml** (these belong in `.sentinel/config.json` or environment):
- `api.port`, `api.*`, `tls.*`
- `log.*`, `logging.*`
- `state.*` (except high-level), any passphrase material
- `data_dir`
- Any vault or token values

**Environment always wins** for overrides. `SENTINEL_VAULT_PASSPHRASE` must never appear in any committed file.

See `skills/sre-config/SKILL.md` (activated on config file paths) and root AGENTS.md "Vault and secrets".
