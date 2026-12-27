# Sentinel SRE — Agent Orientation (`bare`)

This project is an M7+ Sentinel Runtime Environment (SRE). Read installed skills under `.claude/skills/` (starting with `sre-core` and `sre-lua`) before authoring flows.

## Core Commands

- Validate SRE structure and kit compilation: `sentinel sre validate -p .` (or `snlite -p . sre validate`)
- Run all flow fixtures and Lua unit tests: `sentinel sre test -p .` (or `snlite -p . sre test`)

## M7 Authoring Rules

- **Flow entrypoints (`<kit>/fl/*.lua`):** Every flow must return a single handler function: `return function(ctx) ... end`.
- **Flow sidecars (`<kit>/fl/*.yaml`):** Optional metadata sidecar declaring `name`, `description`, `triggers`, `input`, `limits`, and `requires`. Never declare `events:` in `kit.yaml`.
- **Libraries (`<kit>/lib/*.lua` and `shared/*.lua`):** Pure Lua modules loaded via `require("<name>")` or `require("shared.<name>")`. Legacy `md/` and `cn/` directories are retired.
- **Skill twins:** Keep a non-empty `*.lua.md` twin alongside every non-test `.lua` file in `fl/` and `lib/`.
- **Tests (`<kit>/test/` and `test/`):** Place declarative `*.yaml` fixtures and `*_test.lua` unit tests under `test/`. Never place `*_test.lua` inside `fl/` or `lib/`.
- **Secrets & capabilities:** Use `sn.*` capabilities (`sn.db`, `sn.kv`, `sn.fs`, `sn.http`, `sn.json`, `sn.log`, `sn.clock`, `sn.crypto`, `sn.secret.ref`). Never use retired pre-M7 APIs.
- **Documentation:** Refer to [docs.ndx-sentinel.com](https://docs.ndx-sentinel.com) for the full M7+ runtime specification.
