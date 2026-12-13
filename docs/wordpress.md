# WordPress (headless platform)

**Unqualified profiles.** Use disposable installations until validation, replay recovery and the live workflow have passed.

The **wp-central** and **wp-edge** bundles implement a three-kit headless WordPress platform. Operators use WordPress admin for content; Sentinel synchronizes to edge nodes.

---

## Three-kit architecture

| Kit | Where it runs | Role |
|-----|---------------|------|
| **sn.wp-central** | Central harness | Docker WordPress stack, change tracker, webhooks, edge registration |
| **sn.wp-preview** | Central harness | Editor preview; canonical templates for edge |
| **sn.wp-edge** | Edge harness(es) | Public SSR from SQLite replica; webhook ingest |

Content flows **WordPress → central → edge**. Templates flow **preview → dispatch → edge**.

The raw WordPress container is internal — operators use the **dedicated WordPress ingress port**, not the container port directly.

---

## Initialize central

```bash
sentinel sre init -p ./my-central --wp-central
```

Creates:

- `sentinel.yaml` with `wp_central` block
- `sn.wp-central/`, `sn.wp-preview/`
- `docker-compose.wp-central.yaml` (dev; floating `:latest` images)

Requires **Docker** on the harness host for the managed stack.

The generated Compose profile mounts the plugin directory. Ensure the WordPress service also mounts this top-level loader under `volumes` before startup.

```yaml
- ./sn.wp-central/sn-wp-loader.php:/var/www/html/wp-content/mu-plugins/sn-wp-loader.php:ro
```

Both mounts must be readable by the WordPress web server. Save Post name permalinks and confirm the plugin version at `/wp-json/sn-wp/v1/status` via the dedicated ingress. See the [disposable trial](wordpress-trial.md) before using the profiles.

---

## Start services

```bash
sentinel harness start -p ./my-central --wp-port 8800
sentinel dashboard start
```

| Service | Default URL |
|---------|-------------|
| Harness API | http://127.0.0.1:8080 |
| Dashboard | http://127.0.0.1:9090 |
| WordPress ingress | http://127.0.0.1:8800 |

Override port: `wp_central.port` in `sentinel.yaml` or `--wp-port` on CLI.

**Bring up WordPress stack:**

```bash
sentinel harness start -p ./my-central --compose-up wp-central --wp-port 8800
```

Or use dashboard **Docker** controls.

---

## First-time WordPress setup

1. Open WordPress ingress URL — complete the WordPress install wizard
2. Create a **dedicated integration user** (not admin day-to-day account)
3. Generate an **Application Password** for REST API access
4. Store credentials in Sentinel vault via dashboard **Secrets**
5. Configure **S3 storage point** for media publication (recommended)

Kit README: `kits/sn.wp-central/README.md` in this repository.

---

## Initialize edge

```bash
sentinel sre init -p ./my-edge --wp-edge
sentinel harness start -p ./my-edge
```

Edge kit **sn.wp-edge** reconciles content from central webhooks into local SQLite and serves public pages via kit templates.

---

## Multi-SRE monorepo

```bash
git init my-wp-platform && cd my-wp-platform
sentinel sre init -p central --wp-central
sentinel sre init -p edge --wp-edge
```

One git repo, two harness deployments (central + edge servers in production).

---

## Production notes

- Pin WordPress and MariaDB image tags (replace dev `:latest` compose)
- TLS terminate at reverse proxy — see [Deployment](deployment.md)
- Back up `_data/wp-central/` and `.sentinel/` on central
- Register edge nodes through central kit flows/API as documented in kit README

---

## Related

- [Kits and bundles](kits-and-bundles.md) — `wp-central`, `wp-edge` bundle lists
- [Deployment](deployment.md) — Cloudflare + Caddy
- [Storage](storage.md) — media buckets
