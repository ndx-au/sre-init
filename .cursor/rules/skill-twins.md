---
name: skill-twins
description: Mandatory paired *.lua.md companions for Lua sources. Read before edits, update after.
paths:
  - "**/*.lua"
  - "**/fl/**/*.lua"
  - "**/md/**/*.lua"
  - "**/cn/**/*.lua"
  - "kits/**/*.lua"
  - "skills/**/*.lua"
  - "**/*_test.lua"
---

# Skill Twin Companions (Lua *.md files)

Every Lua file (flows in `fl/`, modules in `md/`, connectors in `cn/`) **must** have a co-located skill twin:

- `fl/assistant.lua` → `fl/assistant.lua.md`
- `md/agent_memory.lua` → `md/agent_memory.lua.md`

**Mandatory agent behavior:**
- Read the matching `*.lua.md` twin **before** you begin editing the `.lua` source.
- After any semantic change (new secrets, DB usage, error paths, params contract, behavior), append or update the twin with the new facts.
- Twins provide persistent per-artifact memory across sessions and are the primary way to avoid re-explaining the same component on every turn.

This rule is **not** expressed in prose elsewhere; the `paths` glob makes it mechanically conditional on the presence of Lua source files.

Applies in both source `kits/` and installed SRE projects.
