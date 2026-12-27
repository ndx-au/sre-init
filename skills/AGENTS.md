# Agent Skills Development — M7/M8/M9 Orientation (Nested)

**Scope:** Applies when working inside `skills/` (source templates installed to `.claude/skills/<name>/SKILL.md` on flavour init).

## Ownership Boundaries (ADR 0003)

- **`ndx-au/sre-init/skills/`** owns SRE authoring and flavour-specific development skills (`sre-core`, `sre-lua`, `sre-triggers`, `sre-config`, `sre-companion`, `sre-fcms`).
- **`ndx-au/sentinel-docs/skills/`** owns Sentinel product documentation and operator runbook skills (`https://docs.ndx-sentinel.com`).
- **`ndx-au/sentinel-integrations/skills/`** owns third-party integration and migration skills.

Do not duplicate product manual pages or third-party integration guides here.

## Required Skill Format

Each skill directory `skills/<name>/` contains a single `SKILL.md` with YAML frontmatter:

```yaml
---
name: skill-short-name
description: >
  Concise purpose and concrete activation conditions.
paths:
  - "glob/pattern/**/*.ext"
---
```

- Keep skills concise, actionable, and 100% aligned with M7/M8/M9 (`return function(ctx)`, `fl/*.yaml`, `lib/`, `shared/`, `test/`, `sn.secret.ref`, Control v2, `snlite mcp`, `outbound.origins`).
- `skills/AGENTS.md` is source-only guidance and is not installed as a skill in target SREs.
