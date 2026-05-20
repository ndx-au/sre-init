# Core concepts

Sentinel separates the **harness** (compiled runtime) from the **SRE** (your project folder). You edit the SRE; the harness executes it.

---

## Architecture

```
Browser / API client / AI agent
           │
           ▼
    Dashboard (:9090)  ──proxies──►  Harness (:8080)
                                           │
                                           ▼
                              SRE directory (git-tracked)
                              kits, flows, sentinel.yaml
```

- **One harness instance** typically serves **one SRE** (`-p` path).
- **No multi-tenant mode** — one project per deployment keeps operations simple.
- **No external infra** for core features: SQLite state, encrypted vault, Lua VM, cron, webhooks, and events are built in.

---

## Sentinel Runtime Environment (SRE)

The SRE is a normal directory — your git repository (or a subfolder in a monorepo). It contains:

- `sentinel.yaml` — project name, version, git sync, hot-reload
- Kit directories — `sn.core-agent/`, `acme.billing/`, etc.
- `events.yaml` — optional cross-kit event routing
- `.sentinel/` — gitignored machine state (config, databases, vault)

Deployment is: copy or `git pull` the SRE, restart the harness.

---

## Kit

A **kit** is a self-contained module: `{namespace}.{name}/` with a required `kit.yaml`.

| Subdir | Purpose |
|--------|---------|
| `fl/` | Flows (Lua) — auto-discovered |
| `cn/` | Connectors — `sn.cn.{name}.exec(...)` |
| `md/` | Modules — `sn.md.{name}.proc(...)` |
| `fm/` | Forms |
| `pg/` | Page definitions (YAML) |
| `tp/` | HTML templates |
| `pb/` | Public static assets |
| `ct/` | CMS Markdown content |
| `dd/` | Schema definitions |

**Discovery rules:**

- Kit must be a **direct child** of the SRE root (not nested inside another kit).
- Name must match `{namespace}.{name}` (one dot, lowercase).
- Flow ID: `{namespace}-{name}:{flow-file}` — e.g. `sn.core-agent/fl/assistant.lua` → `sn-core-agent:assistant`.

Do **not** list flows in `kit.yaml`; discovery is automatic.

---

## Flow

A **flow** is a Lua script in `fl/` with lifecycle functions:

| Function | When it runs |
|----------|----------------|
| `setup()` | Once before `main` (optional) |
| `main(params)` | Core logic (**required**) |
| `cleanup()` | After success or failure (optional) |
| `failed(err)` | When `main` errors (optional) |

Flows run in a **sandbox**: no arbitrary file I/O or `require`; use `sn.*` APIs.

---

## Trigger

A **trigger** starts a flow automatically:

| Type | Source |
|------|--------|
| **cron** | Schedule (`*/5 * * * *`) |
| **webhook** | HTTP to `/wh/...` or kit webhook paths |
| **event** | Internal pub/sub (`events.yaml`, `sentinel.emit`) |
| **form** | User submits a kit form |
| **manual** | `POST /fl/{id}/run` or dashboard |

Triggers are declared in the flow file (`triggers = { ... }`) or via trigger YAML depending on your kit pattern.

---

## Execution

Each run gets an **execution id**, status (`queued`, `running`, `completed`, `failed`), logs, timing, and optional JSON result. Query via `/ex` or the dashboard.

---

## Secret

Secrets live in `.sentinel/vault.db` (encrypted). Access from flows with `ctx.secret("key")`. Set the vault passphrase with `SENTINEL_VAULT_PASSPHRASE` before starting the harness if encryption is enabled.

---

## Skill twin

Every code file can have a paired `.md` file (`flow.lua` → `flow.lua.md`) capturing purpose, dependencies, and gotchas for humans and AI agents. Do not delete twins the harness manages.

---

## Two configuration layers

| File | In git? | Contains |
|------|---------|----------|
| `sentinel.yaml` | Yes | Project name, version, git sync, hot-reload |
| `.sentinel/config.json` | No | API port, tokens, TLS, logging, marketplace |

See [Configuration](configuration.md).
