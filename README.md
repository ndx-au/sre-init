# sre-init

**Starter kits, bundles, and agent skills** for Sentinel Runtime Environments (SREs).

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

For an offline install, set `SRE_INIT` to the absolute path of this checkout. In an empty directory choose **one** command. The local path selects a source. Use a bundle selector to include kits in these examples.

```bash
# Bare scaffold (zero kits)
sentinel sre init -p . --with-local "$SRE_INIT" -n
# Core automation (five kits)
sentinel sre init -p . --with-local "$SRE_INIT" --with-bundle core -n
# Examples (five kits)
sentinel sre init -p . --with-local "$SRE_INIT" --with-bundle examples -n
```

Complete the offline install in the same directory. Some builds generate an older README linking to missing files. Keep the manual and manifest alongside it. These commands only create missing destinations in a fresh project.

```bash
if [ ! -e docs ] && [ ! -L docs ]; then cp -R "$SRE_INIT/docs" .; fi
if [ ! -e manifest.yaml ] && [ ! -L manifest.yaml ]; then cp "$SRE_INIT/manifest.yaml" .; fi
sentinel sre validate -p .
```

Check the kit count **and names** against the table below. Validation can succeed with zero kits. For a network install, use `sentinel sre init -p . --with-bundle core`. See [Getting started](docs/getting-started.md) for startup.

**WordPress is unqualified.** Validation, replay recovery and the live workflow still need qualification. Use disposable projects for trials.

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

The `sn.telemetry` expiration notice returns a stub with `configured=false`. It sends no email.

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

Check the generated `CLAUDE.md` for agent guidance and the manual above for operator details.

---

## Repository layout

```
docs/           Operator manual (copy separately for offline use)
kits/           Starter and example kits
skills/         Agent skills → .claude/skills/ on bundle install
manifest.yaml   Bundle definitions and harness compatibility
CLAUDE.md       Short agent orientation
README.md       Source guide (the generated project README may differ)
```

Check the [compatibility audit](docs/overhaul-audit.md) for gaps in test and documentation coverage.

---

## Project versioning

New projects get `sentinel.yaml` with:

- `version` — your project semver (default `0.1.0`)
- `sre_init_version` — template set version from this repo when kits/skills are installed

---

## Releases

Tagged at [github.com/ndx-au/sre-init/releases](https://github.com/ndx-au/sre-init/releases). The Sentinel harness resolves kits from this repository at runtime (git, marketplace, or `--with-local`).

When Sentinel behavior changes, update the matching page under [`docs/`](docs/README.md).

---

## Contributing

See [compatibility checks](SUPPORT.md) for the licensed support matrix and public CI commands.

- With Python 3, PyYAML and Sentinel installed, run `python3 scripts/check-install.py --controls` to test fresh projects and failure cases. Use `--sentinel /path/to/binary` to select a harness.
- Run `sentinel sre validate -p .` in each initialized project before opening a PR.
- Keep operator documentation in `docs/`; do not commit local maintainer notes (`LOCAL.md` is gitignored).

Source contributors should read [AGENTS.md](AGENTS.md), the [roadmap](ROADMAP.md) and the [progress log specification](.progress/README.md).
---

## Attribution

The bundled dotProgress specification and optional agent integration come from upstream revision `64c6d08`. Its MIT notice covers those materials. [Progress specification](.progress/README.md) · [Upstream](https://github.com/ndx-au/dotProgress) · [License](.progress/LICENSE)
