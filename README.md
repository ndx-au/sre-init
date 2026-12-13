# sre-init

**Production-ready starter kits, bundles, and agent skills** for Sentinel Runtime Environments (SREs).

The Sentinel harness is distributed separately under license from NDX. This repository is **open-source template content** (MIT) that `sentinel sre init` copies into new projects — kits, skills, and operator docs without `.git/` metadata from this repo.

---

## Operator's Manual

Full documentation for running and extending Sentinel lives in **[`docs/`](docs/README.md)** — an operator-focused manual derived from Sentinel product docs (not harness internals).

| Start here | Topic |
|------------|--------|
| [Getting started](docs/getting-started.md) | Install, init, first flow |
| [Core concepts](docs/concepts.md) | SRE, kits, flows, triggers |
| [CLI reference](docs/cli.md) | Commands you use daily |
| [Writing flows](docs/writing-flows.md) | Lua, APIs, patterns |
| [Kits and bundles](docs/kits-and-bundles.md) | What ships in this repo |
| [Troubleshooting](docs/troubleshooting.md) | Common fixes |

Bookmark: [docs/README.md](docs/README.md) for the complete table of contents.

---

## Quick start

```bash
# Minimal scaffold: sentinel.yaml, .sentinel/, README.md, CLAUDE.md — no kits
sentinel sre init

# Recommended: core automation stack from this repo
sentinel sre init --with-bundle core

# Or install bundles after init
sentinel sre bundle install core

# Air-gapped / no git fetch
sentinel sre init --with-local /path/to/sre-init

# Run
sentinel harness start -p .
sentinel dashboard start   # UI on :9090, proxies harness :8080
```

WordPress profiles:

```bash
sentinel sre init -p central --wp-central
sentinel sre init -p edge --wp-edge
```

See [WordPress guide](docs/wordpress.md).

---

## Bundles

Defined in [`manifest.yaml`](manifest.yaml). Requires harness `>= requires_harness` (currently `>=0.3.0`).

| Bundle | Kits |
|--------|------|
| `core` | sn.core-agent, sn.core-rag, sn.telemetry, sn.tools-http, sn.supervisor |
| `examples` | sn.eg-support, sn.eg-itops, sn.eg-rag-chat, sn.example-support, sn.example-itops |
| `wp-central` | sn.wp-central, sn.wp-preview |
| `wp-edge` | sn.wp-edge |

Kits present in `kits/` but not in a bundle can be copied manually — see [Kits and bundles](docs/kits-and-bundles.md).

---

## Agent skills

Installed to `.claude/skills/` when you use `--with-bundle` or `bundle install`:

| Skill | Use when |
|-------|----------|
| `sre-lua` | Flows, sandbox, `sn.*` / `ctx` APIs |
| `sre-triggers` | Cron, webhooks, events, forms |
| `sre-forms` | Form YAML and submission wiring |
| `sre-config` | `sentinel.yaml` vs `.sentinel/config.json` |
| `sre-n8n-converter` | Migrating n8n exports to kits |

Project-level `CLAUDE.md` (copied on init) is a short agent cheat sheet; the manual above is the deep reference.

---

## Repository layout

```
docs/           Operator's Manual (this repo only — not copied on init)
kits/           Starter and example kits
skills/         Agent skills → .claude/skills/ on bundle install
manifest.yaml   Bundle definitions and harness compatibility
CLAUDE.md       Short agent orientation (copied to SRE root on init)
README.md       This file (copied to SRE root on init)
```

Each kit includes `kit.yaml`, `README.md` (compatibility matrix), Lua tests, and skill twins.

---

## Project versioning

New projects get `sentinel.yaml` with:

- `version` — your project semver (default `0.1.0`)
- `sre_init_version` — template set version from this repo when kits/skills are installed

---

## Releases

Tagged at [github.com/ndx-video/sre-init/releases](https://github.com/ndx-video/sre-init/releases). The Sentinel harness resolves kits from this repository at runtime (git, marketplace, or `--with-local`).

When Sentinel behavior changes, update the matching page under [`docs/`](docs/README.md).

---

## Contributing

- Ship only production-ready kits under `kits/`.
- Run `sentinel sre validate` before opening a PR.
- Keep operator documentation in `docs/`; do not commit local maintainer notes (`LOCAL.md` is gitignored).

Source contributors should read [AGENTS.md](AGENTS.md), the [roadmap](ROADMAP.md) and the [progress log specification](.progress/README.md).
---

## Attribution

The bundled dotProgress specification and optional agent integration come from upstream revision `64c6d08`. Its MIT notice covers those materials. [Progress specification](.progress/README.md) · [Upstream](https://github.com/ndx-au/dotProgress) · [License](.progress/LICENSE)
