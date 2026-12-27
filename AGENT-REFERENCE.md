# sre-init project guide

See [AGENTS.md](AGENTS.md) for standing project workflow rules and [ADR 0003](docs/decisions/0003-multi-flavour-monorepo.md) for the v2 multi-flavour monorepo contract.

This repository is the **source catalog** for Sentinel Runtime Environment (SRE) flavours, reusable M7 kits, and M7/M8/M9 agent skills. The Sentinel harness binary (`sentinel` / `sndev` for Server; `snlite` / `snlitedev` for Companion) is maintained in a separate repository.

**Authoritative Sentinel docs:** [docs.ndx-sentinel.com](https://docs.ndx-sentinel.com).

---

## Layout

```text
sre-init/
  AGENTS.md           # standing agent workflow & roadmap rules
  AGENT-REFERENCE.md  # this file — source catalog orientation
  CLAUDE.md           # short pointer for Claude Code discovery
  README.md           # human overview
  manifest.yaml       # schema_version: 2 flavour catalog
  flavours/<slug>/    # thin SRE skeletons (sentinel.yaml, README.md, optional shared/)
  kits/<ns.name>/     # single-source-of-truth M7 starter kits
  skills/<name>/      # slim M7/M8/M9 agent skills
  docs/               # catalog docs, overhaul audit, and ADRs
  scripts/            # catalog.py (static CI) and cross-edition qualification
  .claude/rules/      # glob-scoped M7 rules (flow-constraints, kit-yaml, sentinel-yaml, skill-twins)
```

Nested orientation files:
- [kits/AGENTS.md](kits/AGENTS.md) — M7 kit authoring rules (`fl/*.lua`, `fl/*.yaml`, `lib/*.lua`, `*.lua.md`, `test/`).
- [skills/AGENTS.md](skills/AGENTS.md) — M7/M8/M9 skill authoring rules and ownership boundaries.

---

## Sentinel Editions & Runtime Surfaces (M7/M8/M9)

| Edition | Binaries | Primary Surfaces |
|---|---|---|
| **Server** | `sentinel`, `snprod`, `sndev` | Control v2 (`/v2/*`), cron/webhook/event triggers, FCMS, vault & storage |
| **Companion** | `snlite`, `snlitedev` | Local Yin-Yang authority, `snlite mcp`, Control v2 proposals & C3 review, `outbound.origins` |

- **Secrets:** Store credentials in the harness vault; reference them in Lua via opaque `sn.secret.ref("name")`. Never commit tokens or `SENTINEL_VAULT_PASSPHRASE` to git.
- **Validation:** Run `python3 scripts/catalog.py --controls` for static M7 catalog checks, and `sentinel sre validate -p .` / `sentinel sre test -p .` (or `snlite`) in initialized SRE projects.
