# Deployment

Production patterns for running Sentinel behind TLS and optional Docker-backed services.

---

## Recommended production stack

```
Internet → Cloudflare (CDN, DDoS, edge TLS)
         → Caddy on origin (origin TLS, reverse proxy)
         → Sentinel harness (127.0.0.1:8080 only)
```

**Why three layers:** Cloudflare filters abuse; Caddy provides Full (Strict) origin certificates; Sentinel never binds to a public interface.

---

## Harness configuration

`.sentinel/config.json` on the server:

```json
{
  "api": {
    "port": 8080,
    "tokens": ["<openssl rand -hex 32>"],
    "debug_mode": false
  },
  "state": {
    "encrypt_db": true
  }
}
```

Set vault passphrase in the systemd unit or container env:

```ini
Environment=SENTINEL_VAULT_PASSPHRASE=...
```

Deploy SRE to e.g. `/opt/sentinel-sre` — `git pull` + `systemctl restart sentinel-harness`.

---

## Caddy example

```caddyfile
api.example.com {
    reverse_proxy 127.0.0.1:8080
}
```

Use Cloudflare origin certificates for Full (Strict) mode. Point DNS to your server through Cloudflare proxy.

**CMS public site:** reverse-proxy `/ct/` or kit pages on a separate hostname as needed.

---

## systemd unit (sketch)

```ini
[Unit]
Description=Sentinel harness
After=network.target

[Service]
Type=simple
User=sentinel
WorkingDirectory=/opt/sentinel-sre
Environment=SENTINEL_VAULT_PASSPHRASE=...
ExecStart=/usr/local/bin/sentinel harness start -p /opt/sentinel-sre
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

Run dashboard on an admin-only network or SSH tunnel.

---

## Docker

Sentinel treats Docker as an **optional capability**:

| Docker available | Features |
|------------------|----------|
| Yes | Compose stacks, managed Postgres, managed RAG DB, wp-central stack |
| No | Manual Postgres connections still work; Docker UI disabled cleanly |

**Sentinel inside a container** without socket mount: Docker features disabled — expected.

**Security:** mounting `/var/run/docker.sock` grants host-level control; restrict to trusted admin hosts only.

---

## WordPress central on Docker

Dev compose from `--wp-central` is not production-hardened:

- Pin image versions
- Persistent volumes under `_data/wp-central/`
- Firewall WordPress ingress to admin networks where possible

See [WordPress](wordpress.md).

---

## Checklist

- [ ] Harness listens on localhost only
- [ ] API token + no debug mode
- [ ] TLS at proxy; HSTS via Cloudflare
- [ ] Backup `.sentinel/state.db`, `vault.db`, kit DBs
- [ ] Monitor `GET /hl`
- [ ] Log rotation for harness stdout/journal

---

## Edge without Cloudflare

Caddy or nginx can terminate TLS directly with Let's Encrypt if you do not use Cloudflare — same principle: proxy to `127.0.0.1:8080`, do not expose the harness port publicly.
