# sre-init

**Multi-flavour boilerplate SRE monorepo** for Sentinel Runtime Environments (M7+), serving both **Sentinel Server** (`sentinel` / `snprod` / `sndev`) and **Sentinel Companion** (`snlite` / `snlitedev`).

The Sentinel harness is distributed separately under license from NDX. This repository is **open-source template content** (MIT) consumed by `sentinel sre init --flavour <name>` and `snlite sre init --flavour <name>`.

For the full Sentinel harness, Lua M7 runtime, CLI, Control v2, and Companion documentation, see **[docs.ndx-sentinel.com](https://docs.ndx-sentinel.com)**.

---

## Architecture (v2)

`sre-init` uses a two-layer monorepo layout defined in [ADR 0003](docs/decisions/0003-multi-flavour-monorepo.md):

```text
flavours/<slug>/   Thin SRE skeletons (sentinel.yaml, README.md, optional shared/)
kits/<ns.name>/    Single-source-of-truth reusable M7 kits (fl/, lib/, test/)
skills/<name>/     Slim M7/M8/M9 agent skills → .claude/skills/<name>/SKILL.md
manifest.yaml      schema_version: 2 catalog (flavours, editions, kit & skill composition)
docs/              Catalog docs, overhaul audit, and ADRs
scripts/           Static catalog validator (catalog.py) and cross-edition qualification
```

Every flavour declares an `edition` (`companion`, `server`, or `both`). Sentinel Companion (`snlite`) allows `companion` and `both` flavours and fails closed on `server`-only flavours.

---

## Available v2 Flavours

| Flavour | Edition | Kits | Skills | Purpose |
|---|---|---|---|---|
| `bare` | `both` | — | `sre-core`, `sre-lua` | Minimal empty SRE with M7 layout and agent guidance |
| `companion` | `companion` | `agent.starter` | `sre-core`, `sre-lua`, `sre-companion` | Personal Yin-Yang Companion SRE for `snlite` + AI harnesses (`snlite mcp`, Control v2) |
| `server-ops` | `server` | `sn.ops-starter` | `sre-core`, `sre-lua`, `sre-triggers`, `sre-config` | Server automation SRE with cron, webhook, and event sidecars |
| `fcms` | `server` | `sn.fcms-site` | `sre-core`, `sre-lua`, `sre-fcms` | File CMS website SRE with Markdown content, templates, and contact intake |

WordPress flavours (`wp-central`, `wp-preview`, `wp-edge`) are explicitly deferred from the v2 baseline (see [ADR 0003](docs/decisions/0003-multi-flavour-monorepo.md)).

---

## Quick Start

### Sentinel Server (`sentinel` / `sndev`)

```bash
# List available flavours
sentinel sre init --list-flavours

# Initialize a server-ops or fcms SRE
sentinel sre init -p ./my-ops --flavour server-ops -n
sentinel sre validate -p ./my-ops
sentinel sre test -p ./my-ops
```

### Sentinel Companion (`snlite` / `snlitedev`)

```bash
# List available flavours
snlite sre init --list-flavours

# Initialize a Companion SRE (bare or companion)
snlite -p ./my-companion sre init --flavour companion
snlite -p ./my-companion sre validate
snlite -p ./my-companion sre test
snlite -p ./my-companion audit
```

Pass `--with-local /path/to/sre-init` to test against a local checkout, or `--ref <branch-or-tag>` to pin a specific upstream ref.

---

## Validation & Qualification

Run the static M7 catalog validator and known-bad control self-tests (requires Python 3 and PyYAML):

```bash
python3 scripts/catalog.py --require-flavours --controls
```

Run full live cross-edition qualification with local `sndev` and `snlitedev` binaries:

```bash
python3 scripts/qualify.py --controls --sndev /path/to/sndev --snlite /path/to/snlitedev
```

See [SUPPORT.md](SUPPORT.md) for the observed v2 qualification matrix, [docs/README.md](docs/README.md), and the [overhaul audit](docs/overhaul-audit.md).

Source contributors should read [AGENTS.md](AGENTS.md), [AGENT-REFERENCE.md](AGENT-REFERENCE.md), the [roadmap](ROADMAP.md), and the [progress log specification](.progress/README.md).

---

## Attribution

The bundled dotProgress specification and optional agent integration come from upstream revision `64c6d08`. Its MIT notice covers those materials. [Progress specification](.progress/README.md) · [Upstream](https://github.com/ndx-au/dotProgress) · [License](.progress/LICENSE)
