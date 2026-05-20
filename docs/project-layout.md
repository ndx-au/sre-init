# Project layout

A Sentinel project is a folder of files the harness reads at startup. This page describes the SRE root, kit directories, and the gitignored `.sentinel/` runtime directory.

---

## SRE root

```
my-project/
  sentinel.yaml          # Project identity (git-tracked)
  events.yaml            # Optional cross-kit event → flow map
  README.md              # Operator notes (from init)
  CLAUDE.md              # Agent orientation (from init)

  sn.core-agent/         # Kit directories (flat, not nested)
  sn.core-rag/
  acme.billing/

  .sentinel/             # Harness runtime (gitignored)
```

**Multi-SRE repos:** run `sentinel sre init -p subdir/...` so each SRE has its own `sentinel.yaml` and kits; share repo-level `CLAUDE.md` and `.gitignore` at the git root.

---

## Kit directory

```
sn.core-agent/
  kit.yaml               # Manifest (required)
  README.md              # Operator docs + compatibility matrix
  fl/                    # Flows — one .lua per flow
  cn/                    # Connectors
  md/                    # Modules (+ optional _test.lua)
  fm/                    # Forms
  pg/                    # Pages
  tp/                    # Go HTML templates
  pb/                    # Public assets
  pv/                    # Private assets (local access rules)
  ct/                    # CMS Markdown
  dd/                    # Data definitions
  dc/                    # Extra documentation
```

**Flow ID rule:** `sn.core-agent/fl/my-flow.lua` → `sn-core-agent:my-flow` (dots in kit name become dashes in the ID).

---

## events.yaml

Wires internal events and form submission keys to flows:

```yaml
events:
  order.completed:
    flows: [sn-billing:invoice]
  kf.sn.core.contact:
    flows: [sn-core:handle-contact]
```

Form keys use the `kf.{namespace}.{kit}.{form}` pattern. Emit events from Lua with `sentinel.emit("order.completed", {id = 123})`.

---

## The `.sentinel/` directory

**Gitignored.** Contains machine-local state — back it up in production, never commit secrets.

| Path | Purpose |
|------|---------|
| `config.json` | API port, auth tokens, TLS, logging, marketplace |
| `state.db` | Executions, triggers metadata, backup plans, RAG tables |
| `vault.db` | Encrypted secrets |
| `cms.db` | Markdown parse cache (safe to delete — rebuilds from `ct/`) |
| `harness-{port}.pid` | Daemon PID file |
| `data/{ns}.{name}.db` | Per-kit SQLite |
| `data/uploads/` | Form file uploads |
| `backups/` | Local backup artifacts |
| `certs/` | TLS material when enabled |

Repo root may also include **`storage-points.local.json`** (gitignored) for S3 endpoint definitions.

**Dashboard note:** the dashboard CLI may use `~/.sentinel/dashboard.db` for console metadata when not attached to a project path.

---

## What init creates

| Source | Created files |
|--------|----------------|
| `sentinel sre init` | `sentinel.yaml`, `.sentinel/config.json`, repo `.gitignore` |
| `--with-bundle core` | Kits from [manifest](../manifest.yaml) + `.claude/skills/` |
| `--wp-central` | `sn.wp-central/`, `docker-compose.wp-central.yaml`, `wp_central` in `sentinel.yaml` |
| `--wp-edge` | `sn.wp-edge/` |

See [Kits and bundles](kits-and-bundles.md) for bundle contents.

---

## Version fields in sentinel.yaml

```yaml
name: my-project
version: 0.1.0              # Your project semver
sre_init_version: 1.0.0     # Template set version when kits were installed
```

`requires_harness` in **this repo's** `manifest.yaml` states the minimum harness version for bundles.
