# Writing flows

Flows are Lua scripts in `{kit}/fl/`. They are the unit of automation in Sentinel.

---

## Lifecycle

```lua
triggers = {
  cron("0 * * * *"),
  webhook("/stripe"),
  event("order.created"),
}

function setup()
  -- Optional initialization
end

function main(params)
  -- Required — core logic
  ctx.log("info", "processing", "id", params.id)
  return { ok = true }
end

function cleanup()
  -- Always runs after main (success or handled path)
end

function failed(err)
  ctx.log("error", "failed: " .. tostring(err))
end
```

| Function | Runs when |
|----------|-----------|
| `setup` errors | `failed` → `cleanup` (main skipped) |
| `main` succeeds | `cleanup` |
| `main` errors | `failed` (not `cleanup`) |

`params` is a table from the trigger (webhook fields, event payload, cron metadata). Guard nil: `local x = params and params.x`.

---

## Context (`ctx`)

| API | Purpose |
|-----|---------|
| `ctx.log(level, msg, ...)` | `debug`, `info`, `warn`, `error` |
| `ctx.secret("name")` | Vault secret |
| `ctx.execution_id` | Current run UUID |
| `ctx.flow_name` | e.g. `sn-core-agent:assistant` |
| `ctx.trigger_type` | `cron`, `webhook`, `event`, `manual`, `form` |
| `ctx.params` | Merged query/body (webhook/manual) |
| `ctx.req` | `{method, path, headers, files}` (webhook/manual) |
| `ctx.fm["kf.ns.kit.form"]` | Form submission fields |
| `ctx.get` / `ctx.set` | Project state KV (when enabled) |

---

## Built-in APIs (`sn.*`)

### HTTP and JSON

```lua
local resp = sn.http.get("https://api.example.com/data", { timeout_ms = 30000 })
local resp = sn.http.post(url, body, { headers = { Authorization = "Bearer " .. ctx.secret("token") } })
local data = sn.json.dec(resp.body)
local out = sn.json.enc({ ok = true })
```

### Database (kit-scoped SQLite)

Always use placeholders:

```lua
sn.db.exec("INSERT INTO t (id, v) VALUES (?, ?)", id, value)
local rows = sn.db.query("SELECT * FROM t WHERE id = ?", id)
local row = sn.db.query_one("SELECT * FROM t WHERE id = ?", id)
sn.db.transaction(function()
  sn.db.exec("UPDATE t SET v = ? WHERE id = ?", 1, "a")
end)
```

### Events, time, crypto

```lua
sentinel.emit("order.completed", { id = 123 })
local now = sn.time.now()   -- RFC3339
sn.sleep(2)
local sig = sn.crypto.hmac_sha256(key, body)
```

### Connectors and modules

```lua
sn.cn.http.exec({ method = "GET", url = "https://example.com" })
sn.md.mymodule.proc({ input = data })
```

### AI, memory, RAG (feature-gated)

`sn.ai`, `sn.memory`, and `sn.rag` may return explicit errors if disabled in dashboard release controls.

### Backups (read-only)

```lua
sn.backup.plans()
sn.backup.runs({ limit = 10, status = "failed" })
sn.backup.running()
sn.backup.status()
```

Do not implement backup scheduling in flows — observe harness backup events instead:

- `backup.schedule.synced`
- `backup.run.started`
- `backup.run.completed`
- `backup.run.failed`

### WebSocket

```lua
sn.ws.publish("channel", sn.json.enc({ event = "update" }))
```

---

## Sandbox rules

**Allowed:** `base`, `table`, `string`, `math`, curated `sn.*`, `ctx`, `sentinel`.

**Not allowed:** `io.*`, `os.*` (except `os.date`), `require`, `load`, arbitrary filesystem access.

Use `sn.cn.file.exec` for controlled file operations when a connector provides it.

---

## Webhook security

Register HMAC verification on the trigger so invalid signatures never reach `main`:

```lua
function setup()
  webhook("/stripe", {
    auth = "hmac",
    key = "stripe_webhook_secret",  -- vault secret name
    alg = "sha256",
    sig_hdr = "Stripe-Signature"
  })
end
```

Rate limits and IP allowlists can be set in `sentinel.yaml` under `webhooks:`.

---

## Patterns

| Pattern | Guide section |
|---------|----------------|
| Idempotent webhook handling | Store event IDs in `sn.db` before processing |
| Retries and backoff | Loop with `sn.sleep` and caps |
| Event cascades | `sentinel.emit` + `events.yaml` subscribers |
| Form → flow | `events.yaml` + `ctx.fm` |

For extended examples (cron, error handling, multi-kit coordination), see kit READMEs under `kits/sn.eg-*` in this repository.

---

## Skill twins

Before editing a flow, read `flow.lua.md`. After meaningful changes, update the twin with purpose, dependencies, triggers, and gotchas.

---

## Testing

Colocate `my-flow_test.lua` beside `my-flow.lua`. Run validation:

```bash
sentinel sre validate
```
