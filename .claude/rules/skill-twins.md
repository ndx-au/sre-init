---
name: skill-twins
description: Mandatory paired *.lua.md companions for M7+ Lua sources in fl/ and lib/. Read before edits, update after.
paths:
  - "**/*.lua"
  - "**/fl/**/*.lua"
  - "**/lib/**/*.lua"
  - "kits/**/*.lua"
  - "flavours/**/*.lua"
---

# Skill Twin Companions (Lua `*.lua.md` files)

Every non-test Lua file in `fl/` or `lib/` **must** have a co-located, non-empty skill twin:

- `fl/run.lua` → `fl/run.lua.md`
- `lib/helpers.lua` → `lib/helpers.lua.md`

Test files live under `test/` (`test/*.yaml` and `test/*_test.lua`) and do not require `*.lua.md` twins.

**Mandatory agent behavior:**
- Read the matching `*.lua.md` twin **before** editing the `.lua` source.
- Update the twin **after** any semantic change (new `sn.secret.ref` names, DB schema, error paths, input/output contract, or sidecar triggers).

Applies in both source `kits/` and initialized SRE projects.
