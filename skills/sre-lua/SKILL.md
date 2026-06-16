---
name: sre-lua
description: >
  Lua flow development reference for Sentinel SRE projects. Use this skill when writing
  or editing flow files (.lua in fl/ directories), working with the Lua sandbox, using
  ctx globals (ctx.log, ctx.secret, ctx.params, ctx.req, ctx.fm), the sn namespace
  (sn.http, sn.json, sn.db, sn.crypto, sn.ws, sn.time, sn.sleep, sn.backup, sn.ai, sn.memory, sn.rag), connectors (sn.cn.*),
  modules (sn.md.*), sentinel.emit(), or sn.test assertions. Also covers flow patterns
  (lifecycle hooks vs trigger-return) and skill twin companions.
paths:
  - "**/*.lua"
  - "**/fl/**/*.lua"
  - "**/md/**/*.lua"
  - "**/cn/**/*.lua"
  - "kits/**/*.lua"
  - "fl/**/*.lua"
  - "md/**/*.lua"
---


# Writing Flows — Sandbox, Built-in API, ctx Globals

## Flow File Structure

Every flow file lives at `{ns}.{name}/fl/{flow}.lua`. Flow ID format: `{ns}-{name}:{flow}` (dots→dashes).
Example: `sn.core-agent/fl/assistant.lua` → `sn-core-agent:assistant`

The harness supports **two flow patterns**. Both are first-class.

### Pattern A — Lifecycle Hooks (4 required hooks)

Used by the main execution path: cron, webhook, event triggers, and manual `/fl/{id}/run` calls.

```lua
-- Optional: declare triggers (synced at load time)
triggers = {
  cron("*/5 * * * *"),
  webhook("/hook/path"),
}

-- Required hooks
function setup()   end   -- initialization; error here → failed() → cleanup()
function main(params) end -- core logic; params table from trigger; return value stored as result
function cleanup() end   -- always runs, even on error
function failed()  end   -- runs when setup/main/cleanup errors

-- Optional hook
function timeout() end   -- runs if execution exceeds deadline
```

All four hooks (`setup`, `main`, `cleanup`, `failed`) are **required**. `timeout` is optional.
`main(params)` receives a Lua table with trigger-specific fields (see sre-triggers skill for per-trigger params).
For webhook/manual triggers, merged query+body fields are available as `params.*` keys, and also via `ctx.params` (table) and `ctx.req` (request metadata).

Lifecycle order:
- Success: `setup → main → cleanup`
- Setup fails: `setup → failed → cleanup`
- Main fails: `setup → main → failed → cleanup`
- Cleanup fails: `setup → main → cleanup → failed`
- Timeout: `setup → main → timeout [→ failed if timeout errors] → cleanup`

### Pattern B — Trigger-Return (return table with `run` function)

Used by the form execution path (`ExecuteFlowWithFormContext`, `ExecuteFlowWithKitContext`).
The script **returns** a table with `triggers` and a `run(ctx)` function. No global hooks needed.

```lua
-- Flow returns a table instead of defining global hooks
return {
  triggers = {
    event("fm.contact"),
    cron("0 * * * *"),
  },

  run = function(ctx)
    -- ctx.trigger = { type = "form", event = "fm.contact" }
    -- ctx.form    = { ... form field data ... }
    -- ctx.kit     = { namespace, kit_name, form_name, page } (kit forms only)
    -- ctx.log(level, msg)
    ctx.log("info", "Received: " .. ctx.trigger.event)
    return {status = "ok"}
  end,
}
```

**When to use which:**
- **Pattern A** — Standard flows triggered by cron, webhooks, events, or manual run. All four hooks required.
- **Pattern B** — Flows wired to form submissions. Receives form data via `ctx.form`. No lifecycle hooks; the `run(ctx)` function handles everything.

---

## Sandbox

**Allowed libraries**: `base` (print/pairs/ipairs/type/tostring/tonumber/error/pcall/xpcall), `table`, `string`, `math`

**Blocked**: `io.*`, `os.*`, `debug.*`, `loadfile`, `dofile`, `load`

Use `sn.*` APIs for all I/O, networking, and system operations.

---

## ctx Globals

```lua
ctx.log(level, msg, ...)       -- levels: "debug","info","warn","error"
ctx.secret("key")              -- read from vault (never log the return value)
ctx.pg("name")                 -- get page renderer for page named "name"

-- STUBS (state KV store not yet wired)
ctx.get("ns:key")              -- STUB: always returns nil
ctx.set("ns:key", val)         -- STUB: no-op

-- Execution metadata (read-only)
ctx.execution_id               -- UUID of current execution
ctx.flow_name                  -- e.g. "sn-core-agent:assistant"
ctx.trigger_type               -- "cron"|"webhook"|"event"|"manual"|"form"
ctx.started_at                 -- RFC3339 timestamp

-- Trigger context (webhook/manual only, read-only)
ctx.params                     -- table of merged query+body fields (string values)
ctx.req                        -- {method, path, headers (lowercase keys), files}
ctx.req.headers["content-type"] -- header access example

-- Form context (read-only, set by form submission)
ctx.fm["kf.{ns}.{name}.{form}"].{field}  -- e.g. ctx.fm["kf.sn.mykit.contact"].email
ctx.data.{field}               -- shortcut: ctx.data.email (same data, no stub key)
```

**Note:** `ctx.get()`/`ctx.set()` are stubs — they compile but do nothing. Use `params` argument to `main()` for trigger data, `ctx.params`/`ctx.req` for webhook/manual request details, and `ctx.fm` for form data.

---

## sn Namespace

### JSON
```lua
local s = sn.json.enc(table)   -- table → JSON string
local t = sn.json.dec(string)  -- JSON string → table
```

### HTTP
```lua
local resp = sn.http.get(url, opts)
local resp = sn.http.post(url, body, opts)
local resp = sn.http.put(url, body, opts)
local resp = sn.http.del(url, opts)
-- opts: {headers={["X-Foo"]="bar"}, timeout=30}
-- resp: {status=200, body="...", headers={...}}
```

### WebSocket
```lua
local ws = sn.ws.connect(url, opts)
ws:send(msg)
local msg = ws:recv()
ws:close()
```

### Socket-Backed Protocol Guidance

When `sn.ws` is used against an external protocol, treat the peer as hostile or inconsistent.

- Do not assume transport state equals application-session state. A socket can look connected while auth, subscriptions, or protocol state are stale.
- On explicit "connect" or "test connection" actions, prefer a forced reconnect over reusing a cached socket.
- After reconnect, replay protocol initialization explicitly:
  - auth / identify
  - subscription registration
  - capability negotiation
- Expect the first request after reconnect to fail. Make it idempotent when possible and retry once after full re-init.
- Distinguish handshake frames from normal response frames. Protocols like OBS may send `Hello`/auth frames when you expected a request-response frame.
- Keep reconnect logic in connectors or modules, not spread across multiple flows.
- Persist enough state to re-auth cleanly, but do not assume the runtime will give Lua a structured re-auth callback.
- Use bounded debug logging for verbose socket traces. High-volume diagnostics are acceptable only when persistence is capped.
- Wrap protocol calls with `pcall()` when you need to turn transport/protocol failures into structured flow errors.

Recommended split:
- `cn/*.lua`: socket open/close, protocol handshake, request/response framing, reconnect policy
- `md/*.lua`: business operations, retries that are business-safe, persistence of operator-facing state
- `fl/*.lua`: thin trigger/form entrypoint only

### Database
```lua
-- Always use parameterized queries — never string concatenation
sn.db.exec("INSERT INTO t VALUES (?, ?)", val1, val2)
local rows = sn.db.query("SELECT * FROM t WHERE id = ?", id)
local row  = sn.db.query_one("SELECT * FROM t WHERE id = ?", id)
sn.db.transaction(function()
  sn.db.exec("INSERT ...")
  sn.db.exec("UPDATE ...")
end)
```

### Crypto
```lua
local mac = sn.crypto.hmac_sha256(key, data)
local h   = sn.crypto.sha256(data)
local b   = sn.crypto.random_bytes(n)   -- returns hex string
```

### Time / Sleep
```lua
local t = sn.time.now()    -- returns RFC3339 string
sn.sleep(seconds)          -- fractional seconds OK: sn.sleep(0.5)
```

### Null
```lua
sn.null    -- Lua nil proxy for JSON null
```

### Event Emission
```lua
sentinel.emit("order.created", {id=123, amount=99.0})
-- fires EventBus subscribers matching the pattern
```

### Backup Observation
```lua
local plans, err = sn.backup.plans()
local runs, err = sn.backup.runs({limit=10, status="failed"})
local running = sn.backup.running()
local status, err = sn.backup.status()
```

`sn.backup` is read-only. The harness owns backup execution and emits:
- `backup.schedule.synced`
- `backup.run.started`
- `backup.run.completed`
- `backup.run.failed`

### AI, Memory, and RAG
```lua
local resp, err = sn.ai.chat({
  model = "claude-3-5-sonnet",
  messages = {
    { role = "user", content = "Summarize the incident." }
  }
})

local recent, err = sn.memory.get_recent("agent-1", "session-1", { limit = 10 })

local docs, err = sn.rag.search({
  query = "database failover runbook",
  limit = 5,
  tags = {"incident"},
})
```

Feature-gated behavior:
- `sn.ai` returns `"sn.ai is disabled"` when release controls disable AI.
- `sn.memory` returns `"sn.memory is disabled"` when memory is disabled.
- `sn.rag` returns `"sn.rag is disabled"` or an initialization error until RAG is ready.

---

## Connector Pattern

Connectors are registered as `sn.cn.{name}.*`:
```lua
local result = sn.cn.http.exec({method="GET", url="https://api.example.com"})
local result = sn.cn.smtp.exec({to="user@example.com", subject="Hi", body="..."})
local result = sn.cn.file.exec({op="read", path="/data/file.txt"})
```

## Module Pattern

Modules are registered as `sn.md.{name}.*`:
```lua
local out = sn.md.transform.proc({input=data, template="..."})
local ok  = sn.md.validate.proc({schema=s, data=d})
```

---

## Testing

```lua
sn.test.ok(value, "message")
sn.test.eq(a, b, "message")
sn.test.neq(a, b, "message")
sn.test.type(value, "string", "message")
sn.test.contains(str, substr, "message")
sn.test.throws(fn, "message")
```

---

## Skill Twin Companions

Every Lua file gets an auto-spawned `.lua.md` companion (e.g. `assistant.lua.md`) for persistent agentic context. These files survive across executions and can store notes, learned facts, or conversation history for the flow.

Before handoff, run `sentinel sre validate` and `sentinel sre test <kit>/` so missing skill twins or Lua tests are caught early.

---

## Common Patterns

```lua
-- Safe HTTP call with error check
function main(params)
  local resp = sn.http.get("https://api.example.com/data")
  if resp.status ~= 200 then
    error("unexpected status: " .. resp.status)
  end
  local data = sn.json.dec(resp.body)
  return {status = "ok", data = data}
end

-- Webhook: access merged query+body params
function main(params)
  local event = params.event        -- from query string or JSON body
  local id = params.id
  ctx.log("info", "Webhook received", "event", event, "id", id)
  -- Also available as ctx.params.event, ctx.req.method, ctx.req.headers, etc.
  return {processed = true}
end

-- Using secrets safely
function main(params)
  local token = ctx.secret("api_token")
  local resp = sn.http.get("https://api.example.com", {
    headers = {["Authorization"] = "Bearer " .. token}
  })
  -- token is registered for log sanitization automatically
end
```
