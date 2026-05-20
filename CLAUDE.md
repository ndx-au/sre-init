# Sentinel SRE — Agent Orientation

You are inside a **Sentinel Runtime Environment (SRE)**. This folder of Lua scripts, YAML configs, and templates is executed by a separate Go binary called the **harness**. **You only modify SRE files — never the harness.**

```bash
sentinel harness start -p <path/to/sre> # Start harness (default port 8080)
sentinel dashboard start               # Start dashboard separately
```

All API responses are **HTTP 200**. Errors appear in the JSON body:
```json
{"ok": false, "err": "ERR_CODE", "msg": "description"}
```

Read `sentinel.yaml` and each kit's `kit.yaml` to understand what this project does.
Run `sentinel kit validate` before handing off kit changes; it checks manifests, skill twins, tests, and README compatibility notes.

---

## Directory Structure

```
{ns}.{name}/           # Kit root (e.g. sn.core/)
  kit.yaml             # Required manifest
  kit.yaml.md          # Skill twin (auto-spawned)
  fl/                  # Flows (Lua) — auto-discovered, never list in kit.yaml
  cn/                  # Connectors (sn.cn.*)
  md/                  # Modules (sn.md.*)
  fm/                  # Form definitions (YAML)
  pg/                  # Page definitions — presence = UI kit
  tp/                  # Go templates (.html)
  pb/                  # Public static assets
  pv/                  # Private files
  db/                  # Kit-scoped SQLite
  dc/                  # Documentation
  sk/                  # Skill files

events.yaml            # Cross-kit form→flow wiring
sentinel.yaml          # Project config (in git)
.sentinel/             # Harness runtime — gitignored
  config.json          # Per-machine infrastructure config
  state.db             # Execution history, trigger state
  cms.db               # Content cache
  vault.db             # Encrypted secrets (if vault enabled)
```

**Skill twins**: Every code file gets an auto-spawned `.md` companion (e.g. `flow.lua` → `flow.lua.md`). They persist context across agent sessions — see the **Skill Twins** section below. Do not delete them.

---

## Flows

Each `.lua` file in `fl/` is auto-discovered. Flow ID: `{ns}-{name}:{flow}` (dots→dashes).

```lua
-- sn.core/fl/my-flow.lua  →  ID: sn-core:my-flow

triggers = {
  cron("*/5 * * * *"),
  webhook("/hook/path"),
  event("order.created"),
}

function setup()   end   -- init; error → failed() → cleanup()
function main(params) end -- core logic (required); params table from trigger
function cleanup() end   -- always runs
function failed(err) end -- runs on error
```

Run: `POST /fl/sn-core:my-flow/run`

---

## Lua API

```lua
-- Context
ctx.log("info", "msg", "key", val)     -- debug|info|warn|error
ctx.get("ns:key")                      -- STUB: always returns nil (state KV not yet wired)
ctx.set("ns:key", val)                 -- STUB: no-op (state KV not yet wired)
ctx.secret("key")                      -- vault secret
ctx.execution_id                       -- current execution UUID
ctx.flow_name                          -- e.g. "sn-core:my-flow"
ctx.trigger_type                       -- cron|webhook|event|manual|form
ctx.params                             -- merged query+body fields (webhook/manual only)
ctx.req                                -- {method, path, headers, files} (webhook/manual only)

-- HTTP
sn.http.get(url, opts)                 -- {status, body, headers}
sn.http.post(url, body, opts)          -- opts: {headers={}, timeout=30}

-- JSON
sn.json.enc(table)                     -- table → JSON string
sn.json.dec(string)                    -- JSON string → table

-- Database (kit-scoped SQLite)
sn.db.exec("INSERT INTO t VALUES (?, ?)", v1, v2)
sn.db.query("SELECT * FROM t WHERE id = ?", id)
sn.db.query_one("SELECT * FROM t WHERE id = ?", id)
sn.db.transaction(function() ... end)

-- Events / Time / Crypto
sentinel.emit("order.created", {id = 123})
sn.time.now()                          -- RFC3339
sn.sleep(seconds)
sn.crypto.hmac_sha256(key, data)

-- Backup observation (read-only)
sn.backup.plans()
sn.backup.runs({limit=10, status="failed"})
sn.backup.running()
sn.backup.status()
```

**Sandbox**: Only `base`, `table`, `string`, `math` allowed. All I/O via `sn.*` APIs.

---

## Connectors & Modules

```lua
-- Connector: sn.cn.{name}.exec({...})
sn.cn.http.exec({method="GET", url="https://api.example.com"})

-- Module: sn.md.{name}.proc({...})
sn.md.transform.proc({input=data, template="..."})
```

---

## Events & Forms

`events.yaml` wires events to flows:
```yaml
events:
  order.completed:
    flows: [sn-billing:invoice]
  kf.sn.core.contact:              # form submission event
    flows: [sn-core:handle-contact]
```

Emit from Lua: `sentinel.emit("order.completed", {id = 123})`
Access form data: `ctx.fm["kf.sn.core.contact"].email`

The harness also emits backup lifecycle events:
- `backup.schedule.synced`
- `backup.run.started`
- `backup.run.completed`
- `backup.run.failed`

---

## Key API Routes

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

URL construction: `sn.core/fl/assistant.lua` → `POST /fl/sn-core:assistant/run`

---

## Skills

| Skill | Use When |
|-------|----------|
| `sre-lua` | Writing flows, sandbox, built-in API |
| `sre-triggers` | Cron, webhooks, events, forms |
| `sre-forms` | Form YAML, field types, templates |
| `sre-config` | sentinel.yaml + .sentinel/config.json |

Skills are located in `.claude/skills/` and auto-trigger based on context.

Bundled starter kits ship with `sentinel init`, including:
- `sn.core-agent`
- `sn.core-rag`
- `sn.tools-http`
- `sn.supervisor`
- `sn.eg-support`
- `sn.eg-itops`
- `sn.eg-rag-chat`
- `sn.example-support`
- `sn.example-itops`

Scaffold presets are available for common workflows:
- `sentinel flow new assistant --kit sn.my-kit --preset agent`
- `sentinel connector new lookup --kit sn.my-kit --preset tool`
- `sentinel module new knowledge --kit sn.my-kit --preset rag`

---

## Skill Twins — REQUIRED Agent Workflow

Every code file has an auto-spawned `.md` companion in the same directory. These **skill twins** persist context across agent sessions — purpose, dependencies, gotchas, design decisions, and change history. They are the primary way agents communicate with future agents.

**This is not optional.** Treat skill twin discipline as a hard requirement.

### Read Before, Write After

1. **BEFORE editing any code file**, you MUST read its skill twin first (the `.md` file with the same name). It contains context left by previous agent sessions. If it doesn't exist yet, note this — you will create one after your edit.
2. **AFTER making meaningful changes**, you MUST update the skill twin immediately. Do this right after the edit — not batched at the end of a session.

### What to Capture

Skill twins answer: *"What does a future agent need to know to work on this file confidently?"*

| Section | Contents |
|---------|----------|
| **Purpose** | What the file does and why it exists |
| **Dependencies** | Secrets, DB tables, connectors, modules, other flows it calls |
| **Triggers** | How it's invoked (cron, webhook, event, form, manual) |
| **Key decisions** | Non-obvious design choices and reasoning |
| **Gotchas** | Edge cases, ordering constraints, known limitations |
| **Recent changes** | Date + brief description of significant modifications |

Not every section applies to every file — use judgement.

### Pairing Rule

```
fl/assistant.lua     → fl/assistant.lua.md
cn/stripe.lua        → cn/stripe.lua.md
fm/contact.yaml      → fm/contact.yaml.md
kit.yaml             → kit.yaml.md
sentinel.yaml        → sentinel.yaml.md
```

### When Not to Update

- Trivial whitespace / formatting changes
- If the twin already accurately describes the current state

---

## Proactive Skill & Documentation Improvement

Agents MUST take initiative to keep skills and documentation accurate as the project evolves. This is a core responsibility — not something the user should need to ask for.

### When to Act

During any session, actively look for these opportunities:

1. **Stale skill twins** — If a twin describes behavior that no longer matches the code, fix it.
2. **Missing skill twins** — If a code file has no `.md` companion and you're working in the area, create one.
3. **Outdated `.claude/skills/`** — If a skill file describes old behavior after your changes, update it and flag the change.
4. **Missing skills** — If you notice a pattern or workflow that agents would benefit from having documented, **propose creating a new skill**. Describe what it would cover and ask the user for approval.
5. **CLAUDE.md drift** — If this file describes patterns or conventions that have changed, flag it.

### How to Act

- **Small fixes** (stale names, corrected references): Just fix them. Mention briefly: *"Updated skill twin for X."*
- **Meaningful updates** (new sections, changed architecture): Fix them and explain what changed.
- **New skills or structural changes**: Propose to the user before creating.

### The Goal

Every agent session should leave the project's documentation **more accurate than it found it**. Agents are active maintainers of skills, not passive consumers. The user should not need to remember to ask — agents surface improvements naturally as they encounter drift.

---

## Common Mistakes

1. **Listing flows in kit.yaml** — flows auto-discover from `fl/`
2. **String concat in SQL** — always use parameterized queries `(?, ?)`
3. **Missing events.yaml entry** — forms won't trigger flows without it
4. **Forgetting namespace guard** — `sn.cn = sn.cn or {}` before adding
5. **HTTP error status codes** — always 200, errors in body
6. **Deleting skill twins** — `.md` files are auto-managed
7. **Trying to run long-lived operational work inside flows** — backups stay harness-owned; flows should observe them via `sn.backup` and backup events
8. **Skipping skill twins** — MUST read `.md` twin before editing, MUST update twin after editing
9. **Ignoring stale documentation** — if you see drift in skills/twins/CLAUDE.md, fix it or flag it
