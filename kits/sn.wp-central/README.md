# sn.wp-central

Managed-core WordPress control-plane starter for Sentinel.

This starter kit is the mandatory upstream half of the `sn.wp` platform:

- it assumes WordPress runs inside a Sentinel-managed Docker Compose stack
- it treats the dedicated `wp-central` ingress port as the only supported public/admin boundary for the managed WordPress stack
- it keeps the raw WordPress container private to the host
- it defines the operator-facing assumptions for stack health, ingress, and central-to-edge replication

Phase 0 focus:

- core topology and ingress policy
- stack bootstrap expectations
- central-issued route and asset contract shape
- operator-visible status surface
- mu-plugin for change tracking, REST API, and preview URL rewriting

Local bootstrap path:

1. `sentinel init ./my-central --wp-central`
2. `sentinel harness start -p ./my-central --compose-up wp-central --wp-port 8800`
3. access `wp-admin` through `http://127.0.0.1:8800`, not the raw container bind

Development defaults:

- Docker images float on `:latest` during active kit/runtime development
- container data persists under `./_data/wp-central/*`
- raw WordPress HTTP stays on `127.0.0.1:18080`
- WordPress is configured to respect forwarded host/proto headers from `sn.wp-central`
- dedicated WordPress ingress defaults to port `8800`

Expected topology:

- tailnet `wp-admin` access targets the dedicated `wp-central` ingress port
- optional external reverse proxy targets the dedicated `wp-central` ingress port
- raw WordPress HTTP stays on an internal-only bind such as `127.0.0.1:18080`

## Included Components

- `md/control_plane.lua`: phase-0 central topology, ingress, and replication contract helpers.
- `fl/status.lua`: lightweight operator-facing status payload for early integration.

## WordPress Mu-Plugin (`wp-plugin/`)

The `wp-plugin/` directory contains a WordPress must-use plugin. WordPress also needs a top-level loader in its must-use plugin directory. It is mounted read-only at `/var/www/html/wp-content/mu-plugins/sn-wp/`.

### Capabilities

| Component | File | Purpose |
| --- | --- | --- |
| Bootstrap | `sn-wp.php` | Entry point; loads all classes on `init` |
| Change Tracker | `includes/class-change-tracker.php` | Records content changes (posts, pages, terms, media) with monotonic sequence numbers in `wp_sn_wp_events` |
| REST API | `includes/class-rest-api.php` | Exposes event replay feed and edge node registration endpoints |
| Preview | `includes/class-preview.php` | Rewrites WordPress preview URLs to route through the Sentinel preview kit |

### REST API Endpoints

All endpoints are registered under the `sn-wp/v1` namespace.

| Method | Path | Auth | Description |
| --- | --- | --- | --- |
| `GET` | `/wp-json/sn-wp/v1/events?since_seq=0&limit=100` | `edit_posts` | Replay feed of content change events |
| `POST` | `/wp-json/sn-wp/v1/edge/register` | `edit_posts` | Register an edge node with callback URL and lease |
| `POST` | `/wp-json/sn-wp/v1/edge/heartbeat` | `edit_posts` | Renew edge node lease and acknowledge sequence |
| `GET` | `/wp-json/sn-wp/v1/status` | Public | Plugin version, event count, max sequence, active edge nodes |

### Preview URL Rewriting

Set the `sn_wp_preview_url` WordPress option to the base URL of the Sentinel harness (e.g. `http://127.0.0.1:8800`). When set, WordPress preview links are rewritten to route through the `sn.wp-preview` kit's preview page instead of the default WordPress preview.

### Installation

In `docker-compose.wp-central.yaml`, keep the generated directory mount and add the loader mount under the WordPress service before starting it.

```yaml
volumes:
  - ./sn.wp-central/wp-plugin:/var/www/html/wp-content/mu-plugins/sn-wp:ro
  - ./sn.wp-central/sn-wp-loader.php:/var/www/html/wp-content/mu-plugins/sn-wp-loader.php:ro
```

Ensure the web server can read both mounts. Set permalinks to Post name, save them and confirm `GET /wp-json/sn-wp/v1/status` through the dedicated ingress returns the installed version. A nested directory alone can leave the routes unregistered.

## Skill Twins

- `md/control_plane.lua.md`
- `fl/status.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Docker capability preferred | Designed around managed Docker Compose stacks |
| Docker | Required for managed WordPress stack | Uses `docker-compose.wp-central.yaml` or equivalent |
| Reverse proxy | Optional upstream | TLS termination may happen before the harness |
| Tailnet access | Supported | `wp-admin` should still hit the dedicated `wp-central` ingress, not the raw container |

## Test Coverage

- `md/control_plane_test.lua`
- `fl/status_test.lua`
