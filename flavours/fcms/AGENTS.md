# FCMS SRE Agent Orientation

This project is a Sentinel Server File CMS Runtime Environment (`fcms` flavour) targeting the M7 unified Lua runtime.

## Directory Conventions

- `ct/` — Markdown content files with YAML frontmatter.
- `pg/` — Page route definitions (`name`, `path`, `title`, `public`).
- `tp/` — Go `html/template` (`.gohtml`) layouts.
- `pb/` — Public static assets (CSS, images, scripts).
- `fm/` — Contact and intake form definitions (`.yaml`).
- `fl/` — M7 Lua flows (`return function(ctx) ... end`) with `*.yaml` sidecars subscribing to `kf.<kit>.<form>` events and `*.lua.md` skill twins.
- `lib/` — Pure Lua helper modules with `*.lua.md` twins.
- `test/` — Isolated `flowtest` YAML fixtures and `*_test.lua` unit tests.

## Validation

Always run `sentinel sre validate -p .` and `sentinel sre test -p .` before committing.

See `.claude/skills/sre-core/SKILL.md` when installed, and [Sentinel CMS Documentation](https://docs.ndx-sentinel.com/sentinel-cms).
