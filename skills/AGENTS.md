# Agent Skills Development — orientation (nested)

**Scope:** This file applies when working inside the `skills/` directory (the source templates that become `.claude/skills/` or `.cursor/skills/` after `sentinel sre init --with-bundle` or bundle install). Complements per-skill `SKILL.md` files.

## Skill Format (required)
Every skill directory contains a single `SKILL.md` with YAML frontmatter:

```yaml
---
name: skill-short-name
description: >
  One-line purpose. Use this skill when <concrete conditions on files, tasks, or APIs>.
paths:
  - "glob/pattern/**/*.ext"
  - "another/glob"
---
# Body with reference tables, code samples, checklists
```

- `name`: used for loading / identification.
- `description`: must state the activation conditions clearly (what files or tasks cause an agent to pull this skill).
- `paths`: array of glob patterns. The skill is loaded conditionally only on path match (or explicit tool request) rather than at every session start. Use accurate globs:
  - Lua flows & modules: `["**/*.lua", "fl/**", "md/**", "cn/**"]`
  - Forms + templates: `["**/fm/**/*.yaml", "**/tp/**/*.gohtml", "**/events.yaml"]`
  - Config: `["**/sentinel.yaml", "**/.sentinel/config.json"]`
  - n8n conversions: `["**/*n8n*.json", "**/n8n*"]` or broad during conversion sessions.
  - Storage / backups (operator actions): often broad (`["**"]`) or activated by API surface mentions; keep description as the primary filter.

## Content Guidelines
- Focus on **reference + examples** an agent can directly apply (code snippets, tables of ctx/sn fields, validation rules, error cases).
- Include "Common Patterns" or "Pitfalls" sections where relevant.
- Do **not** duplicate global SRE rules that belong in root AGENTS.md.
- For operator skills (`sn-storage`, `sn-backups`): emphasize the API surface (`/st`, `/bk/*`) and preflight (vault check via `/api/config`).
- For repo-specific (`sre-init`): call out that it is for maintaining *this* sre-init repository; agents must read `LOCAL.md` first in a checkout.

## Installation to Target Projects
- `skills/` contents (the `*/SKILL.md` files) are copied to `.claude/skills/<name>/SKILL.md` (or `.cursor/...`) by the harness `bundle install` / init machinery.
- The `skills/AGENTS.md` itself is source-only guidance and should not be treated as an installed skill in target SREs.

## Workflow
- Edit the skill source here.
- If the skill affects kit templates, consider whether an example kit or test needs update.
- Run `sentinel sre validate` at the SRE root after changes that impact generated projects.
- Update the skill's own `description` and `paths` when its activation conditions change.

See individual `skills/*/SKILL.md`, root AGENTS.md (for harness control, layout, vault), and `kits/AGENTS.md` (for kit authoring).
