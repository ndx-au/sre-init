# HTTP API

The harness serves a REST API on `api.port` (default **8080**). The dashboard proxies the same API on **9090**.

**Convention:** HTTP status is always **200**. Check the JSON body:

```json
{ "ok": true, "data": { ... } }
{ "ok": false, "err": "ERR_CODE", "msg": "Human-readable detail" }
```

**Authentication:** production uses `Authorization: Bearer <token>` from `.sentinel/config.json`. Dashboard requests may use signed headers (`X-Sn-Sig`).

---

## Health and kits

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/hl` | Health summary |
| GET | `/hl/runtime` | SRE path, project name, `public_url` |
| GET | `/hl/kt` | List kits (`on`/`off` state) |
| POST | `/hl/reload` | Reload entire SRE |
| POST | `/hl/kt/{ns}/{name}/rl` | Reload one kit |
| POST | `/hl/kt/{ns}/{name}/off` | Disable kit |
| POST | `/hl/kt/{ns}/{name}/on` | Enable kit |

---

## Flows and executions

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/fl` | List flows |
| POST | `/fl/{id}/run` | Run flow (body → `params`) |
| GET | `/ex` | List executions (`?s=failed`, limits) |
| GET | `/ex/{id}` | Execution detail |
| GET | `/ex/{id}/lg` | Execution logs |
| GET | `/lg` | System logs (`?lv=error`) |
| GET | `/lg/live` | Live log stream (SSE) |

**Flow ID:** `sn.core-agent/fl/hello.lua` → `sn-core-agent:hello`

```bash
curl -X POST http://localhost:8080/fl/sn-core-agent:hello/run \
  -H "Content-Type: application/json" \
  -d '{"name":"Alice"}'
```

---

## Triggers and secrets

| Prefix | Purpose |
|--------|---------|
| `/tr` | Trigger CRUD |
| `/sc` | Vault secrets |
| `/pg` | PostgreSQL connection registry |
| `/st` | Storage points (S3-compatible) |
| `/fm` | Global forms index |

---

## Kit HTTP surface

When kit routes are registered (depends on `default_kit` / `keyhole`):

| Pattern | Purpose |
|---------|---------|
| `GET /kt/{ns}/{name}` | Kit home page |
| `GET /kt/{ns}/{name}/{page}` | Named page |
| `POST /kt/{ns}/{name}/fm/{form}` | Form submit |
| `GET /kt/{ns}/{name}/pb/*` | Public assets |
| `ANY /kt/{ns}/{name}/wh/*` | Kit webhooks |

---

## Webhooks

```
ANY /wh/*
```

Registered paths come from flow `webhook("/path")` definitions.

---

## CMS

Slash form in URLs: `sn/cms` not `sn.cms`.

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/cm/{ns}/{name}/*` | Content JSON (`?raw=1` for editor) |
| GET | `/cm/{ns}/{name}/_tree` | Slug tree |
| POST/PUT/DELETE | `/cm/{ns}/{name}/*` | Create/update/delete `ct/` files |
| GET | `/ct/{ns}/{name}/{template}/*` | Rendered HTML (cached) |

See [CMS](cms.md).

---

## Backups

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/bk/plans` | Backup plans |
| GET | `/bk/runs` | Run history |
| POST | `/bk/plans/{id}/run` | Trigger run |

---

## Remote CLI

Point CLI at a remote harness:

```bash
export SENTINEL_HOST=http://prod.example.com:8080
export SENTINEL_API_KEY=<token>
sentinel run sn-core-agent:hello -p .
```

---

## Error codes

Common `err` values include authentication failures, unknown flow IDs, and validation errors. The `msg` field contains operator-readable detail — use execution logs (`/ex/{id}/lg`) when `msg` is not enough.
