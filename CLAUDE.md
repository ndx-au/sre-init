# Sentinel SRE — Agent Orientation

You are working in a **Sentinel Runtime Environment (SRE)** — Lua, YAML, and templates executed by the **harness** (Go binary). **Modify SRE files only; do not change the Sentinel harness** unless you are explicitly doing harness development.

**Operator manual:** [sre-init docs](https://github.com/ndx-video/sre-init/tree/main/docs) (configuration, flows, API, deployment).

**Local notes (`LOCAL.md`):** If this checkout has a `LOCAL.md` at the repo root, read it for machine-specific paths and maintainer workflow. That file is meant to be **customized per user**, is **not** part of what `sentinel sre init` distributes, and is ordinarily **gitignored** — do not expect it in every clone or in end-user SRE projects.

```bash
sentinel harness start -p <path/to/sre>   # API default :8080
sentinel dashboard start                  # UI default :9090
sentinel sre validate                     # before handing off kit changes
```

All API responses use **HTTP 200**; errors are in the JSON body:

```json
{"ok": false, "err": "ERR_CODE", "msg": "description"}
```

Read `sentinel.yaml` (project identity, git-tracked) and each kit's `kit.yaml`. Machine-specific ports and secrets live in `.sentinel/config.json` (gitignored) — see skill `sre-config` or the [configuration guide](https://github.com/ndx-video/sre-init/blob/main/docs/configuration.md).

---

## Project layout

```
sentinel.yaml             # Project config (in git)
events.yaml               # Optional cross-kit event → flow map
{namespace}.{name}/       # Kit directories (flat under SRE root)
.sentinel/                # Harness runtime (gitignored)
```

Starter bundles (`core`, `examples`, `wp-central`, `wp-edge`) are defined in the [sre-init manifest](https://github.com/ndx-video/sre-init/blob/main/manifest.yaml).

---

## Kit directory structure

```
{ns}.{name}/              # e.g. sn.core-agent/
  kit.yaml                # Required manifest (do not list flows here)
  kit.yaml.md             # Skill twin
  README.md               # Compatibility matrix required for shipped kits
  fl/                     # Flows (.lua) — auto-discovered
  cn/                     # Connectors → sn.cn.{name}.exec(...)
  md/                     # Modules → sn.md.{name}.proc(...)
  fm/                     # Forms (YAML)
  pg/                     # Pages (YAML) — presence implies UI kit
  tp/                     # Go html/template
  pb/                     # Public static assets
  pv/                     # Private files
  ct/                     # CMS Markdown content
  dd/                     # Data definitions (schema YAML)
  db/                     # Kit-scoped SQLite (runtime)
  dc/                     # Kit documentation
  sk/                     # Kit-local skill files

events.yaml               # Cross-kit event → flow wiring (SRE root)
sentinel.yaml             # Project config (in git)
.sentinel/                # Harness runtime (gitignored)
  config.json             # Per-machine infra
  state.db                # Executions, triggers
  cms.db                  # Content cache
  vault.db                # Encrypted secrets
```

**Skill twins:** Every code file has an auto-spawned `.md` companion (`flow.lua` → `flow.lua.md`). Do not delete them. Required workflow below.

---

## Flows

Each `.lua` in `fl/` is auto-discovered. Flow ID: `{ns}-{name}:{flow}` (dots → dashes).

```lua
-- sn.core-agent/fl/assistant.lua  →  sn-core-agent:assistant

triggers = {
  cron("*/5 * * * *"),
  webhook("/hook/path"),
  event("order.created"),
}

function setup() end
function main(params) end   -- required
function cleanup() end
function failed(err) end
```

Run manually: `POST /fl/sn-core-agent:assistant/run`

Two patterns exist (lifecycle hooks above vs trigger-return handlers); see skill `sre-lua` and harness docs. Prefer lifecycle hooks for cron/webhook/event/manual unless a preset uses the other style.

Scaffold:

```bash
sentinel sre flow new assistant --kit sn.my-kit --preset agent
sentinel sre connector new lookup --kit sn.my-kit --preset tool
sentinel sre module new knowledge --kit sn.my-kit --preset rag
```

---

## Lua API (summary)

Full reference: [Writing flows](https://github.com/ndx-video/sre-init/blob/main/docs/writing-flows.md) and [HTTP API](https://github.com/ndx-video/sre-init/blob/main/docs/http-api.md).

```lua
-- Context
ctx.log("info", "msg", "key", val)
ctx.secret("key")
ctx.execution_id
ctx.flow_name
ctx.trigger_type       -- cron|webhook|event|manual|form
ctx.params               -- webhook/manual merged fields
ctx.req                  -- {method, path, headers, files}
ctx.fm["kf.sn.core.contact"].email
ctx.get("ns:key")        -- state KV (when wired)
ctx.set("ns:key", val)

-- HTTP / JSON / time / crypto
sn.http.get(url, opts)
sn.http.post(url, body, opts)
sn.json.enc(table) / sn.json.dec(string)
sn.time.now()
sn.sleep(seconds)
sn.crypto.hmac_sha256(key, data)

-- Database (kit-scoped SQLite)
sn.db.exec("INSERT INTO t VALUES (?, ?)", v1, v2)
sn.db.query(...) / sn.db.query_one(...) / sn.db.transaction(fn)

-- Events
sentinel.emit("order.created", {id = 123})

-- Connectors & modules (kit-defined)
sn.cn.http.exec({method="GET", url="..."})
sn.md.transform.proc({...})

-- AI / memory / RAG (feature-gated; may return "disabled" errors)
sn.ai.* / sn.memory.* / sn.rag.*

-- WebSocket bus, CMS (when enabled)
sn.ws.*
sn.cms.*

-- Backup observation (read-only; scheduling is harness-owned)
sn.backup.plans() / sn.backup.runs({...}) / sn.backup.running() / sn.backup.status()
```

**Sandbox:** Only `base`, `table`, `string`, `math` (plus curated `sn.*`). No `io.*`, `os.*` (except `os.date`), `require`, or `load`. All I/O through `sn.*`.

---

## Events and forms

`events.yaml` at SRE root:

```yaml
events:
  order.completed:
    flows: [sn-billing:invoice]
  kf.sn.core.contact:
    flows: [sn-core:handle-contact]
```

Harness backup lifecycle events: `backup.schedule.synced`, `backup.run.started`, `backup.run.completed`, `backup.run.failed`.

---

## Key HTTP routes

| Purpose | Route |
|---------|-------|
| Health | `GET /hl` |
| List flows | `GET /fl` |
| Run flow | `POST /fl/{id}/run` |
| Executions | `GET /ex` |
| Live logs | `GET /lg/live` (SSE) |
| Kit page | `GET /kt/{ns}/{name}` |
| Form submit | `POST /kt/{ns}/{name}/fm/{form}` |
| Webhook | `ANY /wh/*` |
| Secrets | `GET /sc`, `POST /sc` |
| Backups | `GET /bk/plans`, `GET /bk/runs`, `POST /bk/plans/{id}/run` |
| CMS JSON | `GET /cm/...` |
| CMS HTML | `GET /ct/...` |

Path rule: `sn.core-agent/fl/assistant.lua` → `POST /fl/sn-core-agent:assistant/run`. See [HTTP API](https://github.com/ndx-video/sre-init/blob/main/docs/http-api.md).

---

## Agent skills (`.claude/skills/`)

| Skill | Use when |
|-------|----------|
| `sre-lua` | Flows, sandbox, APIs, patterns |
| `sre-triggers` | Cron, webhooks, events, forms |
| `sre-forms` | Form YAML, fields, templates |
| `sre-config` | `sentinel.yaml` + `.sentinel/config.json` |
| `sre-n8n-converter` | n8n → Sentinel kit conversion |
Install with init/bundle:

```bash
sentinel sre init --with-bundle core
sentinel sre bundle install core
```

**Starter kits in `core` bundle:** sn.core-agent, sn.core-rag, sn.telemetry, sn.tools-http, sn.supervisor.

**Examples bundle:** sn.eg-support, sn.eg-itops, sn.eg-rag-chat, sn.example-support, sn.example-itops.

---

## Skill twins — required workflow

Skill twins persist context across agent sessions. **Not optional.**

### Read before, write after

1. **Before** editing any code file, read its `.md` twin (same basename). If missing, note it — create/update after the edit.
2. **After** meaningful changes, update the twin immediately (not batched at session end).

### What to capture

| Section | Contents |
|---------|----------|
| Purpose | What the file does and why |
| Dependencies | Secrets, DB, connectors, modules, other flows |
| Triggers | cron, webhook, event, form, manual |
| Key decisions | Non-obvious design choices |
| Gotchas | Edge cases, limits |
| Recent changes | Date + short description |

### Pairing

```
fl/assistant.lua     → fl/assistant.lua.md
cn/stripe.lua        → cn/stripe.lua.md
fm/contact.yaml      → fm/contact.yaml.md
kit.yaml             → kit.yaml.md
```

Skip updates only for trivial formatting or when the twin already matches.

---

## Proactive documentation

Agents maintain docs as they work:

1. Fix stale skill twins and `.claude/skills/` when behavior changes.
2. Create missing twins for code you touch.
3. Propose new skills for recurring patterns (ask user first).
4. Flag or fix `CLAUDE.md` / kit README drift.

Small fixes: apply silently and mention briefly. Structural changes: propose first.

---

## Common mistakes

1. **Listing flows in `kit.yaml`** — flows auto-discover from `fl/`
2. **SQL string concat** — use `(?, ?)` placeholders
3. **Missing `events.yaml` entry** — forms won't trigger flows
4. **Namespace guard** — `sn.cn = sn.cn or {}` before defining connectors
5. **HTTP error status codes** — always 200; errors in JSON body
6. **Deleting skill twins** — auto-managed companions
7. **Long-lived ops in flows** — backups are harness-owned; observe via `sn.backup` and events
8. **Skipping skill twins** — read before edit, update after
9. **Ignoring `sentinel sre validate`** — run before handoff on kit changes
10. **Shipping unfinished kits** — only production-ready kits belong in release bundles
