# Troubleshooting

Common operator issues and how to diagnose them.

---

## Debugging toolkit

| Tool | Command / location |
|------|-------------------|
| Health | `curl http://localhost:8080/hl` |
| Failed runs | `curl http://localhost:8080/ex?s=failed` |
| Execution logs | `curl http://localhost:8080/ex/{id}/lg` |
| System logs | `curl http://localhost:8080/lg?lv=error` |
| Live stream | `curl -N http://localhost:8080/lg/live` |
| Verbose harness | `SENTINEL_LOG_LEVEL=debug sentinel harness start -p .` |
| Dashboard | http://localhost:9090 |

**Strategy:** health → find execution → read logs → enable debug → check harness logs.

---

## Setup mistakes

### Wrong project path

**Symptom:** Kits missing, empty `/fl`, files created in wrong directory.

**Fix:** Always pass `-p` to your SRE root:

```bash
sentinel harness start -p /absolute/path/to/sre
```

### Config in wrong file

**Symptom:** Port or TLS ignored; git settings not applied.

**Fix:**

- `sentinel.yaml` — name, version, git, hot-reload
- `.sentinel/config.json` — port, tokens, TLS, logging

### Vault passphrase not set

**Symptom:** Secrets fail; vault appears empty.

**Fix:**

```bash
export SENTINEL_VAULT_PASSPHRASE='your-passphrase'
sentinel harness start -p .
```

### No kits after init

**Symptom:** Only `sentinel.yaml`, no `sn.*` directories.

**Fix:** Minimal init is intentional. Install bundles:

```bash
sentinel sre bundle install core
```

---

## Startup

### Port already in use

Change `api.port` in `.sentinel/config.json` or stop the conflicting process. Use `--force-reset` only when a stale PID file remains after a crash.

### Authentication errors on every API call

- Set `Authorization: Bearer <token>` matching `config.json`
- Or enable `debug_mode` only in **development** builds

### Kits not loading

- Directory name must be `{ns}.{name}` with exactly one dot
- `kit.yaml` must exist at kit root
- Kit must be direct child of SRE root (not nested)

---

## Flow execution

### Flow not found

Check ID format: `sn.core-agent/fl/hello.lua` → `sn-core-agent:hello` (dots → dashes in kit segment).

### Webhook not firing

- Confirm trigger path matches incoming URL
- Check HMAC secret name exists in vault
- Review harness log for rejected signatures
- External services need **2xx** — Sentinel returns HTTP 200 with `ok: false` in body; some providers expect status 200 with empty body (usually fine)

### Form does not trigger flow

- Add `events.yaml` entry for `kf.{ns}.{kit}.{form}`
- Confirm form submit URL matches kit route registration

### SQL errors

Use parameterized queries only: `sn.db.exec("... WHERE id = ?", id)` — never concatenate user input.

---

## Database and state

### Corrupt or locked SQLite

Stop harness gracefully. Restore `state.db` or kit DB from backup. WAL files (`-wal`, `-shm`) should be copied with the main db.

### CMS content stale

Delete `.sentinel/cms.db` and restart — cache rebuilds from `ct/`.

---

## Docker / WordPress

### Docker page disabled

Harness cannot reach Docker daemon — install Docker, fix socket permissions, or run harness on host (not inside unprivileged container).

### WordPress ingress unreachable

Check `wp_central.port`, `--wp-port`, and compose stack status (`--compose-up wp-central`).

---

## Marketplace / licensing

| Symptom | Check |
|---------|--------|
| Kit install fails signature | Clock skew, corrupted download, retry |
| Login loops | `sentinel login`, network to SKM |
| Grace period warnings | Phone-home status in dashboard |

Use `--with-local PATH --with-bundle core` for offline core installs. The local path alone creates a bare scaffold.

---

## Performance

- Reduce debug logging in production
- Rate-limit noisy webhooks in `sentinel.yaml`
- Large RAG corpora — tune batch size and watch folder scope
- Kit SQLite growth — archive old data in flows

---

## Getting more help

1. `sentinel version` — harness version vs `requires_harness` in [manifest](../manifest.yaml)
2. `sentinel sre validate` — kit structure problems
3. Kit `README.md` compatibility matrix — missing secrets or features
4. [Operator manual index](README.md) — topic guides

When reporting issues to your Sentinel vendor, include: harness version, redacted `/hl` output, execution id, and relevant log excerpts from `/ex/{id}/lg`.
