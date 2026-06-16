---
name: flow-constraints
description: Hard constraints on what belongs in Lua flows vs harness-managed subsystems.
paths:
  - "**/*.lua"
  - "**/fl/**/*.lua"
  - "kits/**/*.lua"
---

# Flow Constraints (What Not To Do In Lua)

- **Backups & long-running archival**: Harness owns `/bk/plans`, storage points (`/st`), and backup execution. Flows must only *observe* via `sn.backup.*` events or the read-only `sn.backup` module. Never implement tar/zip/upload loops or cron "archive everything" jobs inside `main()`.
- **Secrets**: Always `local tok = ctx.secret("name")`. Never hard-code, never log the secret value, never put secrets in `params` or return values that get persisted in results.
- **Database access**: Always use parameterized queries. Never string concatenation for SQL (`sn.db.exec("... WHERE id = ?", id)`).
- **Lifecycle**: Respect the four required hooks for Pattern A flows (`setup`, `main`, `cleanup`, `failed`). Use Pattern B (return {run=...}) only for form-driven flows.
- **Error handling**: Guard I/O boundaries (`sn.http.*`, `sn.json.dec`, `sn.db.*`, connector calls) with `pcall` where failures are expected. Let unexpected errors surface to `failed()`.

These constraints are mechanically scoped to `**/*.lua` (flow, module, and connector sources) via the paths glob rather than English scoping sentences.

Cross-reference: `skills/sre-lua/SKILL.md` and `skills/sre-triggers/SKILL.md`.
