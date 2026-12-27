---
name: sre-lua
description: >
  Authoring M7 Lua flows (fl/*.lua), libraries (lib/*.lua, shared/*.lua),
  sn.* capabilities, and deterministic tests (test/*.yaml, test/*_test.lua).
  Activate when creating or editing Lua flows, modules, or tests.
paths:
  - "**/fl/**/*.lua"
  - "**/lib/**/*.lua"
  - "shared/**/*.lua"
  - "**/test/**/*.yaml"
  - "**/test/**/*_test.lua"
---

# Sentinel M7 Lua Runtime, Capabilities & Testing

## Flow Contract (`fl/<name>.lua`)

Every flow file under `fl/` must return a single function accepting `ctx`:

```lua
return function(ctx)
  local helper = require("helper")
  sn.log.info("handling request")
  return { ok = true, greeting = helper.greet(ctx.input.name) }
end
```

- Do not use legacy lifecycle hooks or table-wrapped entrypoints; the host owns
  timeouts, transaction rollback (`sn.db.transaction`), and slot finalisation.
- **`ctx` is read-only data only:**
  - `ctx.id` — execution ID
  - `ctx.flow` — flow name
  - `ctx.kit` — kit identifier (`<ns>.<name>`)
  - `ctx.input` — decoded input table
  - `ctx.trigger` — trigger metadata table
  - `ctx.meta` — invocation metadata table

## Sandbox & Module `require()` Rules

- Flows and modules are compiled once per catalog generation; every invocation
  and nested `sn.flow.call()` runs in a fresh isolated `LState`.
- **Blocked globals:** `load`, `loadstring`, `loadfile`, `dofile`, `os`, `io`,
  `debug`, and unrestricted `package` searchers are removed.
- **Kit libraries (`lib/<mod>.lua`):** loaded via `require("<mod>")`.
- **Project shared libraries (`shared/<mod>.lua`):** loaded via
  `require("shared.<mod>")`.
- Every non-test `.lua` file in `fl/` and `lib/` requires a non-empty adjacent
  `*.lua.md` skill twin.

## Capability Reference (`sn.*`)

Capability failures raise structured Lua error userdata (`.code`, `.message`,
`.retryable`). Completed HTTP exchanges return normal response tables.

| Namespace | Methods & Notes |
| --- | --- |
| `sn.log` | `debug(msg)`, `info(msg)`, `warn(msg)`, `error(msg)` |
| `sn.json` | `encode(val)`, `decode(str)`, `array(tbl)` (marks empty/sequence table as JSON array) |
| `sn.base64` | `encode(str)`, `decode(str)` (strict std encoding, no CR/LF) |
| `sn.clock` | `now()` (UTC RFC3339Nano), `unix()`, `unix_ms()`, `sleep(ms)` (0..300000 ms) |
| `sn.crypto` | `sha256(str)`, `hmac_sha256(key, data)`, `random_bytes(n)` (1..1024, hex) |
| `sn.http` | `request(opts)`, `get(url, opts?)`, `post(url, opts?)`, `put(url, opts?)`, `delete(url, opts?)`. Returns `{ status, body, headers }`. Default-deny egress allowlist (`outbound.origins`); redirects disabled; `Authorization`/`Cookie`/`Host` headers blocked in `opts.headers` (use `opts.auth`). Echoed credentials fail with `policy.denied`. |
| `sn.secret` | `sn.secret.ref(name)` returns an opaque, non-serializable handle (`tostring` -> `"<secret:redacted>"`). Pass as `auth = sn.secret.ref("API_KEY")` (default `bearer`) or `auth = { ref = sn.secret.ref("API_KEY"), kind = "header"|"basic"|"bearer", header = "X-Api-Key" }`. |
| `sn.fs` | `read(path)`, `write(path, str)`, `append(path, str)`, `delete(path)`, `list(path)`. Symlink-safe; confined to kit read-only + workspace read-write. |
| `sn.db` | `query(sql, ...)`, `one(sql, ...)`, `exec(sql, ...)` (`{ ok, rows_affected, last_insert_id }`), `transaction(fn)`, `schema()`, `open(name)` (Server named PostgreSQL pools). Single data/schema statement only; always use parameterized arguments. |
| `sn.kv` | `get(key)`, `set(key, val, ttl_seconds?)`, `delete(key)`, `increment(key, delta?)`. Backed by `_sn_kv` in kit SQLite; participates in active `sn.db.transaction`. |
| `sn.event` | `sn.event.emit(topic, payload)`. Topic must match `^kf\.[a-zA-Z0-9_-]+(\.[a-zA-Z0-9_-]+)*$`. |
| `sn.flow` | `sn.flow.call(flow_ref, input)`. Runs in a fresh `LState` with inherited cancellation, earliest deadline, intersected authority, and decremented depth. |
| `sn.mail` | `sn.mail.send({ host, port, from, to, subject, body, auth })`. Mandatory STARTTLS; `host:port` must be operator-allowlisted; pass credentials only via `auth = sn.secret.ref(...)` (plaintext username/password fields are rejected). |

## Deterministic Testing (`sre test`)

Place all tests under `<kit>/test/`.

### Declarative Integration Fixtures (`test/<name>.yaml`)

```yaml
name: sync-happy-path
kit: acme.main
clock: "2026-01-15T12:00:00Z"
secrets:
  API_TOKEN:
    value: "stub-token"
    kind: bearer
    origins: ["https://api.example.com"]
http:
  - method: GET
    url: "https://api.example.com/v1/items"
    expect_headers:
      Authorization: "Bearer stub-token"
    status: 200
    headers:
      Content-Type: "application/json"
    body: '{"items":[{"id":1}]}'
steps:
  - name: fetch-and-store
    run: sync
    input: { source: "api" }
    expect:
      result: { ok: true, count: 1 }
      events:
        - topic: kf.acme.main.synced
      db_query:
        sql: "SELECT COUNT(*) AS n FROM items"
        expect_rows:
          - { n: 1 }
```

- Step fields: `run` (flow name) or `submit` (form name with `data:`), `input`,
  and `expect` (`result`, `error`, `events`, `db_query`).
- `result` and `expect_rows` use exact JSON equality.

### Lua Unit Tests (`test/<mod>_test.lua`)

Put pure logic in `lib/<mod>.lua` and test it in `test/<mod>_test.lua` using
`require("<mod>")` and standard `assert(...)`. Run everything with:

```bash
sentinel sre test -p .
```
