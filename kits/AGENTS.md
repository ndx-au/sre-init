# Kit Development — M7+ Agent Orientation (Nested)

**Scope:** Applies when working inside `kits/<namespace>.<name>/` or any installed kit directory.

Kits are the single-source-of-truth unit of reuse and auto-discovery in Sentinel M7+.

## Kit Identity & Layout

- Directory name: `{namespace}.{name}` (for example `agent.starter`, `sn.ops-starter`, `sn.fcms-site`).
- `kit.yaml`: minimal identity manifest (`namespace`, `name`, `version`, `description`). Must **not** contain `events:` or enumerate flows/libraries.
- `fl/*.lua`: M7 flow handlers returning a single function (`return function(ctx) ... end`).
- `fl/*.yaml`: optional sidecars matching `fl/*.lua` declaring `name`, `description`, `triggers`, `input`, `limits`, and `requires`.
- `lib/*.lua`: reusable kit-local Lua libraries (project-wide libraries live in `shared/*.lua`).
- `test/*.yaml` and `test/*_test.lua`: deterministic test fixtures and Lua unit tests discovered by `sentinel sre test` / `snlite sre test`. Zero `*_test.lua` files may be placed in `fl/` or `lib/`.
- `README.md`: concise kit overview, required capabilities, and secret references.

## Skill Twins (`*.lua.md`)

- Every non-test `.lua` file in `fl/` or `lib/` must have a non-empty adjacent `*.lua.md` twin.
- Read the `*.lua.md` twin before editing the `.lua` file, and update it after any semantic change.

## Development Workflow

1. Edit `fl/*.lua`, `fl/*.yaml`, `lib/*.lua`, and `test/`.
2. Update matching `*.lua.md` twins and `README.md`.
3. Use `sn.secret.ref("name")` for opaque secret references; never hard-code credentials.
4. Run `python3 scripts/catalog.py --controls` in `sre-init` and `sentinel sre validate -p .` + `sentinel sre test -p .` in an initialized SRE.
