# Day-to-day operations

Running Sentinel in development and production: dashboard, executions, secrets, backups, and RAG.

---

## Processes

| Process | Default port | Role |
|---------|--------------|------|
| Harness | 8080 | API, flow execution, triggers, vault |
| Dashboard | 9090 | Web UI, BFF proxy to harness |

```bash
sentinel harness start -p /opt/my-sre --daemon
sentinel dashboard start localhost:8080
```

Use `sentinel ps` and harness PID files under `.sentinel/harness-{port}.pid` when running as a daemon.

---

## Health checks

```bash
curl -s http://localhost:8080/hl | jq .
```

Monitor `ok`, subsystem status, uptime, and version. Use in load balancers only against `/hl` — not arbitrary flow routes.

---

## Executions and logs

**List recent failures:**

```bash
curl -s "http://localhost:8080/ex?s=failed"
```

**Execution detail:**

```bash
curl -s http://localhost:8080/ex/<execution-id>
curl -s http://localhost:8080/ex/<execution-id>/lg
```

**Live tail:**

```bash
curl -N http://localhost:8080/lg/live
```

**Debug verbosity:**

```bash
SENTINEL_LOG_LEVEL=debug sentinel harness start -p .
```

### Debugging workflow

1. `GET /hl` — is the harness up?
2. Find execution id (dashboard or `/ex?s=failed`)
3. `GET /ex/{id}/lg` — flow logs
4. `GET /ex/{id}` — error message and params
5. Enable debug logging if still unclear

---

## Secrets

Set via CLI or API (`/sc`):

```bash
export SENTINEL_VAULT_PASSPHRASE='your-passphrase'
sentinel secret set stripe_key "sk_live_..."
```

Flows read secrets with `ctx.secret("stripe_key")`. Never commit secrets to `sentinel.yaml`.

---

## Hot reload

When `hotreload.yaml: full` in `sentinel.yaml`, kit YAML, forms, and pages can reload without restart. Lua flow changes may still require kit reload:

```bash
curl -X POST http://localhost:8080/hl/kt/sn/core-agent/rl
```

---

## Backups

Backups are **harness-managed** — configure plans in the dashboard **Backups** page or `/bk` API.

- Artifacts land under `.sentinel/backups/`
- Optional upload to a [storage point](storage.md)
- Flows observe via `sn.backup.*` and backup lifecycle events

Do not schedule backup jobs inside Lua flows.

---

## RAG (retrieval)

When AI features are enabled:

1. Configure embedding providers on the dashboard **Agents** page (API keys in vault)
2. Open **RAG** — select Postgres connection, embedding provider/model
3. Configure watch folders for ingestion
4. Use **sn.core-rag** module patterns in flows

Managed RAG can provision Postgres automatically when Docker is available on the harness host.

---

## Storage and media

Configure S3-compatible **storage points** for CMS asset URLs and backup uploads. See [Storage](storage.md).

---

## Git sync

If `sentinel.yaml` enables `git.sync: auto`, the harness periodically commits (and optionally pushes) SRE changes. Resolve conflicts per `git.on_conflict` policy (`alert`, `branch`, `pause`).

---

## Production habits

- Pin harness version per environment
- Back up `.sentinel/state.db`, `vault.db`, and `data/*.db`
- Use API tokens; disable debug mode
- Bind harness to localhost; terminate TLS at reverse proxy
- Run `sentinel sre validate` after kit upgrades

See [Deployment](deployment.md) and [Troubleshooting](troubleshooting.md).
