# Kit Development — agent orientation (nested)

**Scope:** This file provides rules that apply when working inside any `*/` kit directory (e.g. `sn.core-agent/`, `acme.billing/`). Loaded via nested directory traversal in addition to root AGENTS.md / CLAUDE.md.

Kits are the unit of reuse and auto-discovery.

## Kit Identity & Discovery
- Directory name `{namespace}.{name}` (e.g. `sn.core-agent`).
- Harness auto-discovers every kit that has a `kit.yaml` + contents under `fl/`. **Do not list flows** (or other artifacts) inside `kit.yaml`.
- Flow ID rule: `sn.core-agent/fl/assistant.lua` → `sn-core-agent:assistant` (replace `.` with `-` in the kit portion).

## Required Files for Shipped Kits
- `kit.yaml` — minimal manifest (name, version, description, author).
- `README.md` — includes **Compatibility Matrix** table (runtime surfaces, required features like `sn.memory`, `ctx`, etc.) + high-level description of what the kit does.
- For every Lua artifact in `fl/`, `md/`, `cn/`: a paired skill twin `*.lua.md` living next to it.
- `_test.lua` alongside modules and flows where applicable (exercised by `sentinel sre test`).

## Skill Twins (Lua companions)
- Read the `*.lua.md` twin **before** editing the corresponding `.lua` source.
- Update / append to the twin **after** any meaningful change (new behavior, secrets used, DB tables, failure modes, important params).
- Twins survive across runs and act as persistent per-file agent memory.

## Development Workflow (inside a kit)
1. Make changes to Lua/YAML/templates.
2. Update the matching skill twin(s).
3. Update the kit `README.md` Compatibility Matrix if you changed the surfaces the kit depends on or provides.
4. Run `sentinel sre validate` (from SRE root) and relevant tests: `sentinel sre test <this-kit-dir>/`.
5. Ensure no secrets are hardcoded (use `ctx.secret(...)`; document names in twins/README).

## Common Kit Pitfalls
- Treating `kit.yaml` as an explicit file manifest (it is not).
- Long-running work or backup logic inside flows — observe `sn.backup.*` events or use harness `/bk` plans instead.
- Omitting skill twins or tests for production kits.
- Using ad-hoc flow names instead of the `{ns}-{name}:{flow}` convention.

See also: root AGENTS.md (global SRE rules), the kit's own `README.md`, and matching `sre-lua` / `sre-forms` / `sre-triggers` skills (activated by file globs).
