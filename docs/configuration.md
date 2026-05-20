# Configuration

Sentinel uses a **two-layer** configuration model: team-shared behavior in git, machine-specific infrastructure out of git.

**Load order:** built-in defaults → `.sentinel/config.json` → `SENTINEL_*` environment variables → CLI flags.

---

## sentinel.yaml (git-tracked)

Lives at the SRE root. Created by `sentinel sre init`.

```yaml
name: my-project
version: 0.1.0
description: What this project does

git:
  sync: auto          # auto | manual | off
  push: true
  interval: 5m
  on_conflict: alert  # alert | branch | pause

hotreload:
  yaml: full          # full | safe
```

**Belongs here:** project metadata, git sync policy, hot-reload behavior, `default_kit` / `wp_central` blocks for WordPress profiles.

**Does not belong here:** API port, bearer tokens, TLS paths, vault passphrase, log levels — use `.sentinel/config.json` or environment variables.

### WordPress central profile

When using `--wp-central`:

```yaml
wp_central:
  port: 8800    # Dedicated WordPress ingress (override with --wp-port)
```

---

## .sentinel/config.json (gitignored)

Machine-local infrastructure. Example production skeleton:

```json
{
  "api": {
    "port": 8080,
    "tokens": ["<64-char-random-token>"],
    "debug_mode": false
  },
  "state": {
    "encrypt_db": true
  },
  "log": {
    "level": "info"
  }
}
```

Generate a token:

```bash
openssl rand -hex 32
```

**Development:** some builds allow `debug_mode: true` so the API accepts requests without a token. **Production:** always use tokens and disable debug mode.

### Keyhole (default kit sites)

When `sentinel.yaml` sets `default_kit`, `keyhole` in `config.json` controls how public kit routes interact with the catch-all site:

| `keyhole` | Behavior |
|-----------|----------|
| `blocked` (default) | Default kit owns `GET /*`; `/kt/...` not on root router |
| `header` | `/kt/...` requires `X-Sentinel-Keyhole` + Bearer |
| prefix (e.g. `"_"`) | Kit routes under `/{prefix}/kt/...` |

See [HTTP API](http-api.md#health-and-kits).

---

## Environment variables

Common overrides (prefix `SENTINEL_`):

| Variable | Effect |
|----------|--------|
| `SENTINEL_VAULT_PASSPHRASE` | Unlock encrypted vault |
| `SENTINEL_LOG_LEVEL` | `debug`, `info`, `warn`, `error` |
| `SENTINEL_DATA_DIR` | Override `.sentinel` location |
| `SENTINEL_API_KEY` | Bearer token for CLI/API |
| `SENTINEL_HOST` | Remote harness URL for CLI |

---

## Security layers

Enable independently:

1. **API authentication** — Bearer tokens in `config.json`
2. **Encryption at rest** — SQLCipher on `state.db`; AES-256-GCM values in `vault.db`
3. **TLS** — Native TLS in harness or reverse proxy (Caddy, nginx)

See [Deployment](deployment.md) for production TLS behind Cloudflare + Caddy.

---

## Deployment checklist

- [ ] `api.debug_mode` is `false`
- [ ] Strong random API token configured
- [ ] `SENTINEL_VAULT_PASSPHRASE` set in service environment (if vault used)
- [ ] `state.encrypt_db` enabled for production
- [ ] Harness bound to localhost; reverse proxy handles public TLS
- [ ] `.sentinel/` backed up (state, vault, kit DBs)
- [ ] `sentinel.yaml` committed; `config.json` and `storage-points.local.json` not committed
