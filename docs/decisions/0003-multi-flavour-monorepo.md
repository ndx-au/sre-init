# ADR 0003: Multi-Flavour Boilerplate SRE Monorepo (M7+)

- **Status:** Accepted
- **Date:** 2026-12-27
- **Deciders:** NDX Sentinel maintainers
- **Context:** [Overhaul Audit](../overhaul-audit.md) (`f6704ac` against `../sentinel@7989868`, M7–M9)

## Context

`sre-init` v1 targeted pre-M7 Sentinel (`v0.3.0`–`v0.5.0`) with flat kit bundles, Pattern A/B Lua flows, `md/` and `cn/` directories, `kit.yaml` `events:`, and Server-only assumptions. Following Sentinel M7 (Unified Lua Runtime & Capability Consolidation), M8 (Control v2, Server & Companion edition split, tri-OS), and M9 (Companion authority, C3 review UI, `snlite mcp`), every v1 kit failed `flowcatalog.ValidateKits`, `sre test` discovered 0 tests, and Companion (`snlite`) had no CLI pathway to consume `sre-init`.

## Decision

Rebuild `sre-init` as a **two-layer, manifest-driven multi-flavour boilerplate SRE monorepo** serving both Sentinel Server (`sentinel` / `snprod` / `sndev`) and Sentinel Companion (`snlite` / `snlitedev`), paired with a unified `--flavour <name>` CLI pathway in `../sentinel`.

### 1. Two-layer monorepo layout

```text
sre-init/
  manifest.yaml           # schema_version: 2, flavours:, optional bundles: compat
  flavours/<slug>/        # Thin SRE skeletons (sentinel.yaml, README.md, optional shared/, compose)
  kits/<ns.name>/         # Single-source-of-truth reusable M7 kits
  skills/<name>/          # Slim M7/M8/M9 agent skills (SKILL.md)
  docs/                   # sre-init catalog docs & ADRs only (product manual lives at docs.ndx-sentinel.com)
  scripts/                # Static catalog validator (catalog.py) & cross-edition qualification
```

- **`flavours/<slug>/`** holds only flavour-specific SRE boilerplate (`sentinel.yaml`, `README.md`, optional `AGENTS.md`, `shared/*.lua`, compose files).
- **`kits/<ns.name>/`** is the single source of truth for reusable M7 starter kits. Flavours reference kits by name in `manifest.yaml` rather than duplicating kit files.
- **`skills/<name>/`** holds slim M7/M8/M9 agent skills installed to `.claude/skills/<name>/SKILL.md`.

### 2. `manifest.yaml` v2 schema

```yaml
schema_version: 2
version: "2.0.0"
requires_harness: ">=0.6.0"

flavours:
  bare:
    edition: both          # companion | server | both
    description: Minimal empty SRE with M7 layout and agent guidance
    path: flavours/bare
    kits: []
    skills: [sre-core, sre-lua]
  companion:
    edition: companion
    description: Personal Yin-Yang Companion SRE for snlite + AI harnesses
    path: flavours/companion
    kits: [agent.starter]
    skills: [sre-core, sre-lua, sre-companion]
  server-ops:
    edition: server
    description: Server automation SRE with cron, webhook, and event sidecars
    path: flavours/server-ops
    kits: [sn.ops-starter]
    skills: [sre-core, sre-lua, sre-triggers, sre-config]
  fcms:
    edition: server
    description: File CMS website SRE with Markdown content, templates, and git-sync
    path: flavours/fcms
    kits: [sn.fcms-site]
    skills: [sre-core, sre-lua, sre-fcms]

# Optional compatibility map for legacy callers (omitted or empty in v2 baseline)
# bundles: {}
```

Required top-level fields:
- `schema_version`: integer `2`.
- `version`: semver string (e.g. `"2.0.0"`).
- `requires_harness`: version constraint string (e.g. `">=0.6.0"`).
- `flavours`: mapping of `<slug>` → `{ edition, description, path, kits, skills }`. During `P00` reset, `flavours: {}` is permitted as a placeholder until `P02` populates the flavour directories; `--require-flavours` enforces non-empty flavours once populated.
- `bundles`: optional compatibility map.

### 3. M7 kit invariants

Every kit under `kits/<ns.name>/` MUST satisfy:
1. `kit.yaml` declares `namespace` and `name` (or `kit-name`) matching the directory name `<ns>.<name>`, and MUST NOT contain legacy `events:`.
2. Every flow in `fl/*.lua` (excluding tests) is an M7 handler returning `return function(ctx) ... end`.
3. Optional trigger/input/limit metadata lives in matching `fl/*.yaml` sidecars (`name`, `description`, `triggers`, `input`, `limits`, `requires`).
4. Reusable Lua libraries live in kit `lib/*.lua` or project `shared/*.lua`. Legacy `md/` and `cn/` directories are forbidden.
5. Every non-test `.lua` file in `fl/` or `lib/` has a non-empty adjacent `*.lua.md` skill twin.
6. Tests live exclusively under `test/` (`test/*.yaml` fixtures and/or `test/*_test.lua` unit tests). Zero `*_test.lua` files may live under `fl/` or `lib/`.
7. Zero retired pre-M7 API calls (`ctx.secret`, `sentinel.emit`, `sn.cn.`, `sn.md.`) in any `.lua` file under `kits/` or `flavours/`. Secrets use opaque `sn.secret.ref`.

### 4. Edition safety rules

Every flavour declares `edition: companion | server | both`:
- **Sentinel Server (`sentinel` / `snprod` / `sndev`):** allows `server`, `both`, and `companion`.
- **Sentinel Companion (`snlite` / `snlitedev`):** allows `companion` and `both`, and **fails closed** on `edition: server` before writing any project files.

### 5. Skill ownership boundary

To prevent contradictory guidance across NDX repositories:
- **`ndx-au/sre-init/skills/`** owns SRE authoring and flavour-specific development skills (`sre-core`, `sre-lua`, `sre-triggers`, `sre-config`, `sre-companion`, `sre-fcms`) installed into initialized projects.
- **`ndx-au/sentinel-docs/skills/`** owns Sentinel product documentation and operator runbook skills (`https://docs.ndx-sentinel.com`).
- **`ndx-au/sentinel-integrations/skills/`** owns third-party integration and migration skills (e.g. `crystallize`).

### 6. Explicit deferral of WordPress flavours

WordPress flavours (`wp-central`, `wp-preview`, `wp-edge`) are retired from the M7 v2 baseline catalog and explicitly deferred. Reintroducing WordPress support requires a dedicated future milestone with a full M7 port and live WordPress/MariaDB qualification.

## Consequences

- `scripts/catalog.py --controls` enforces all M7 structural invariants in public CI without requiring a licensed Sentinel binary.
- `../sentinel` (`P01`) implements `ListFlavours` and `InstallFlavour` in `internal/sreinit` and exposes `--flavour <name>` in both `sentinel` and `snlite`, eliminating Go-hardcoded profile flags.
- Pre-M7 harness compatibility (`v0.3.0`–`v0.5.0`) and the duplicated 20-file `docs/` operator manual are retired.
