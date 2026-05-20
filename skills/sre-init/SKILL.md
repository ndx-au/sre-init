---
name: sre-init
description: >
  Maintainer guide for the ndx-video/sre-init repository — bundles, validation, and
  operator docs. Read LOCAL.md in your checkout first (gitignored, not in public clone).
---

# sre-init repository

**Before any maintainer work:** read `LOCAL.md` at the repo root (local only, gitignored). It contains monorepo paths, release workflow, and what must not appear in public markdown.

## Public layout

| Path | Purpose |
|------|---------|
| `manifest.yaml` | Version, `requires_harness`, bundle → kit lists |
| `kits/` | Production-ready starter kits |
| `skills/` | Agent skills copied to `.claude/skills/` on bundle install |
| `docs/` | Operator's Manual (public) |
| `README.md` | Landing page (embedded on init) |
| `CLAUDE.md` | Short SRE agent orientation (embedded on init) |

## Quality gate

```bash
sentinel sre validate
```

Shipped kits need `README.md` with a compatibility matrix, skill twins for Lua artifacts, and `_test.lua` coverage where applicable.

## Bundles

See `manifest.yaml`: `core`, `examples`, `wp-central`, `wp-edge`. Document new bundle members in `docs/kits-and-bundles.md`.

## Init behavior

- Minimal `sentinel sre init`: no kits.
- `--with-bundle` / `--starter-kits`: copy kits + skills from this repo (no `.git/`).

Release steps and harness sync: **`LOCAL.md` only.**
