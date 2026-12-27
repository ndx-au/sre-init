---
name: flow-constraints
description: Hard constraints on M7+ Lua flows vs harness-managed subsystems.
paths:
  - "**/*.lua"
  - "**/fl/**/*.lua"
  - "**/lib/**/*.lua"
  - "kits/**/*.lua"
  - "flavours/**/*.lua"
---

# Flow Constraints (M7+ Lua Runtime)

- **Flow entry signature**: Every flow file in `fl/*.lua` must return a single handler function (`return function(ctx) ... end`). Declare triggers, input schemas, limits, and capabilities in the adjacent `fl/<name>.yaml` sidecar.
- **Secrets**: Never hard-code, log, or persist raw secret values. Use opaque secret references via `sn.secret.ref("name")` so the harness resolves credentials at the outbound boundary.
- **Database access**: Always use parameterized queries (`sn.db.exec("... WHERE id = ?", id)`). Never concatenate untrusted input into SQL.
- **Backups & long-running archival**: The harness owns backup plans and storage points. Flows may observe backup state or trigger bounded tasks, never run unbounded archive/upload loops.
- **Reusable code**: Place kit-local helpers in `lib/*.lua` and project-wide helpers in `shared/*.lua`.
- **Error handling**: Guard expected I/O failures (`sn.http.*`, `sn.json.*`, `sn.db.*`) with `pcall` and return structured error tables; let unexpected invariant violations surface cleanly.

Cross-reference: `skills/sre-lua/SKILL.md` and `skills/sre-triggers/SKILL.md`.
