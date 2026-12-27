# Server SRE Agent Orientation

This project is a Sentinel Server Runtime Environment (`server-ops` flavour) targeting the M7 unified Lua runtime.

## Key Rules

- Validate changes with `sentinel sre validate -p .` and `sentinel sre test -p .`.
- Every flow in `<kit>/fl/*.lua` must return `function(ctx) ... end` and have an adjacent `*.lua.md` skill twin.
- Declare triggers (`cron`, `webhook`, `event`), `limits`, and `requires` in `<kit>/fl/*.yaml` sidecars — never use legacy `kit.yaml` `events:`.
- Place reusable Lua modules in `<kit>/lib/*.lua` (with `*.lua.md` twins) or project `shared/*.lua`. Never create `md/` or `cn/` directories.
- Use opaque `sn.secret.ref("<name>")` for HTTP credentials; never read raw secrets into Lua.
- Use parameterized `sn.db.exec` / `sn.db.query` for SQLite state.
- Event topics emitted via `sn.event.emit` must use the `kf.<namespace>.<name>` prefix.

See `.claude/skills/sre-core/SKILL.md` when installed, and [Sentinel Documentation](https://docs.ndx-sentinel.com).
