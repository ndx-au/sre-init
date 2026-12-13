# Operator's Manual — Using Sentinel

This manual documents how to **run, configure, and extend** a Sentinel Runtime Environment (SRE). It is written for operators, integrators, and automation authors working in an SRE project — not for contributors to the Sentinel harness itself.

The Sentinel harness is distributed separately (proprietary). This repository ([sre-init](https://github.com/ndx-au/sre-init)) supplies **open-source** starter kits, bundles, and skills that `sentinel sre init` installs into your project.

---

## How to use this manual

| If you want to… | Start here |
|-----------------|------------|
| Install Sentinel and run your first flow | [Getting started](getting-started.md) |
| Understand SRE, kits, flows, and triggers | [Core concepts](concepts.md) |
| Learn what each file and folder does | [Project layout](project-layout.md) |
| Configure ports, TLS, secrets, git sync | [Configuration](configuration.md) |
| Look up CLI commands | [CLI reference](cli.md) |
| Write or edit Lua flows | [Writing flows](writing-flows.md) |
| Use starter kits and bundles from sre-init | [Kits and bundles](kits-and-bundles.md) |
| Review updates to customized starter kits | [Upgrade decision and procedure](decisions/kit-upgrades.md) |
| Build forms, pages, and event wiring | [Forms, events, and UI](forms-events-and-ui.md) |
| Integrate via HTTP | [HTTP API](http-api.md) |
| Run day-to-day (dashboard, logs, backups) | [Operations](operations.md) |
| Publish Markdown content (`/cm`, `/ct`) | [CMS](cms.md) |
| Run headless WordPress (wp-central / wp-edge) | [WordPress](wordpress.md) |
| Verify a disposable WordPress deployment | [WordPress trial](wordpress-trial.md) |
| Deploy behind Caddy/Cloudflare or Docker | [Deployment](deployment.md) |
| Configure S3 storage and backup uploads | [Storage](storage.md) |
| Activate licenses and install marketplace kits | [Licensing and marketplace](licensing.md) |
| Fix common problems | [Troubleshooting](troubleshooting.md) |

---

## Quick reference

```bash
# New project (minimal — no kits)
sentinel sre init

# Recommended starter stack from this repo
sentinel sre init --with-bundle core

# Run
sentinel harness start -p .
sentinel dashboard start

# Health check
curl http://localhost:8080/hl
```

**Defaults:** harness API `http://localhost:8080`, dashboard `http://localhost:9090`.

**API shape:** HTTP status is always **200**; errors appear in the JSON body as `{"ok": false, "err": "...", "msg": "..."}`.

---

## Relationship to your project files

After `sentinel sre init`, your SRE root contains:

| File | Role |
|------|------|
| `sentinel.yaml` | Project identity and team-shared behavior (in git) |
| `.sentinel/config.json` | Machine-local ports, TLS, tokens (gitignored) |
| `CLAUDE.md` | Short agent orientation (copied from sre-init) |
| `README.md` | Project quickstart (copied from sre-init) |
| `{ns}.{name}/` | Kit directories |

The full manual lives in **this repository's `docs/` folder** and is not copied into every init by default. Bookmark [github.com/ndx-au/sre-init/tree/main/docs](https://github.com/ndx-au/sre-init/tree/main/docs) for the latest operator documentation.

See the [kit compatibility audit](overhaul-audit.md) for results on a specific harness build and known WordPress limitations.
