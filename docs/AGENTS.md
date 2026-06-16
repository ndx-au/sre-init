# Operator Documentation — agent orientation (nested)

**Scope:** Rules specific to the `docs/` subdirectory (the public Operator's Manual). Loaded via nested traversal when editing files under `docs/`.

This directory ships the human- and agent-readable reference for running and extending Sentinel SREs. It is **public** and is the deep reference (CLAUDE.md / AGENTS.md in target SREs are intentionally short pointers).

## Content Boundaries
- **Operator-focused only.** Document what an SRE operator or flow author needs: init, CLI, writing flows, kits, config, forms, storage, backups, operations, deployment, WordPress profiles.
- **Never** include:
  - Private harness source paths (`../sentinel/...`, `internal/`, `system-specs/` unless the public API surface needs it).
  - Build/release mechanics (`./build.sh`, monorepo sibling details, `DefaultRef` pins).
  - Implementation details that operators cannot observe or configure.
- When the private harness changes behavior that affects operators:
  1. Read the relevant page in the private harness docs.
  2. Update **only** the matching operator page here (same topic name).
  3. Keep `CLAUDE.md` and root `README.md` (the ones copied on `sentinel sre init`) concise — point to `docs/` or the GitHub tree for depth.

## Maintenance Rules
- Update `docs/README.md` (the index) when adding, removing, or significantly restructuring pages.
- Every page should have a clear "how to use this manual" entry point and practical examples (curl, sentinel commands, YAML/ Lua snippets).
- Prefer linking to GitHub tree for the latest rather than hardcoding versions.
- `docs/` is **not** copied verbatim on `sentinel sre init` (only CLAUDE.md + README.md + selected skills + kits are). Link to the sre-init repo docs for the full manual.

## Cross-References
- Root AGENTS.md / CLAUDE.md: short SRE agent cheat sheet (copied to every project).
- `skills/sre-*`: activated for specific file types (Lua flows, forms, config, etc.).
- `kits/*/README.md` and `kits/AGENTS.md`: kit-specific guidance (travels with installed kits).
- LOCAL.md (this checkout only, gitignored): monorepo paths, release steps, what *not* to leak into public docs.

See `docs/README.md` for the current table of contents and quick-start commands.
