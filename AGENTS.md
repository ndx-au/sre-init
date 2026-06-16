# Sentinel SRE — agent orientation

**Primary doc for AI agents.** Humans use `README.md` for a short checklist.

This directory is a **Sentinel Runtime Environment (SRE)** — kits (Lua/YAML) executed by the **harness** (`bin/sentinel` or `sentinel` on PATH). Modify **SRE files** here; change the **harness binary** only when doing harness development.

**Harness reference:** vendor docs or `~/sentinel/docs/` — read-only unless asked to patch Sentinel.

---

## Agentic harness control

Operators and agents configure the running harness via the **HTTP API** (Bearer token). Cloud credentials go in the **vault** (`POST /st`, `POST /sc`), not in git.

Core loop and preflight (read LOCAL.md, vault check via `/api/config`, load skills by path match, validate after changes, twin discipline, common pitfalls) lives in the **`sre-core`** skill — see `skills/sre-core/SKILL.md`. It is pulled automatically by `paths` globs when you touch `.lua`, `.yaml`, `.md`, `sentinel.yaml`, or root markers in an SRE tree (or this source).

Typical operator skills (activated on relevant context or explicit request):
- `sn-storage` — storage points via `/st`
- `sn-backups` — plans via `/bk/*`

**API-only:** prefer `curl` (or `sentinel` CLI) that talks to the harness HTTP surface. Never bypass the API to touch harness state files directly.

The detailed agent workflow and "common mistakes" checklists have been extracted from this file into the `sre-core` skill (and cross-referenced `.claude/rules/` glob files) so they load only on matching paths rather than on every global session start.

---

## Layout

```text
{sre-root}/
  AGENTS.md           # this file (agents) — global SRE facts + pointers
  CLAUDE.md           # short pointer (Claude Code discovery)
  LOCAL.md            # optional machine binding (gitignored in target projects)
  README.md           # human onboarding
  sentinel.yaml       # project manifest (git)
  {namespace}.{kit}/  # kits — auto-discovered; each may contain its own AGENTS.md
  skills/             # (in sre-init source) or .claude/skills/ (after bundle)
  .env                # gitignored — SENTINEL_API_KEY, HARNESS_URL only
  .sentinel/          # gitignored — harness runtime, vault, state.db
```

Subdirectories ship (or receive on init) their own `AGENTS.md`:
- `kits/AGENTS.md` — loaded when your working directory is inside a kit (nested traversal).
- `docs/AGENTS.md` — operator manual maintenance rules (source repo).
- `skills/AGENTS.md` — rules for authoring the loadable skills themselves.

Centralized glob-scoped rules (no prose "only applies to X") live under `.claude/rules/` and `.cursor/rules/` (e.g. `skill-twins.md`, `sentinel-yaml.md`, `flow-constraints.md`, `kit-yaml.md`). These activate strictly on the declared `paths` globs.

---

## Runtime

| Piece | Typical |
|-------|---------|
| Harness API | `127.0.0.1:8080` (see LOCAL.md / reverse proxy) |
| Dashboard | often `127.0.0.1:9090` — **project may override** (check LOCAL.md) |
| Auth | `Authorization: Bearer` + token from `.env` or `api.tokens[0]` in config |

**HTTP:** status **200** always; check JSON `ok`, `err`, `msg` (and `hint` when present).

**Backups:** harness-owned (`/bk/*`). Flows observe via `sn.backup.*` or events. (See `.claude/rules/flow-constraints.md` for the glob-scoped rule.)

```bash
cd {sre-root}
export SENTINEL_API_KEY=$(grep '^SENTINEL_API_KEY=' .env | cut -d= -f2-)
export HARNESS_URL=$(grep '^HARNESS_URL=' .env | cut -d= -f2-)
# default HARNESS_URL=http://127.0.0.1:8080
curl -s -H "Authorization: Bearer $SENTINEL_API_KEY" "$HARNESS_URL/hl"
curl -s -H "Authorization: Bearer $SENTINEL_API_KEY" "$HARNESS_URL/api/config"
```

**Important:** do not set harness environment variable `SENTINEL_API` — it breaks config loading. Use `HARNESS_URL` in operator `.env` for client scripts only.

---

## Vault and secrets

| Store | Holds |
|-------|--------|
| `.sentinel/vault.db` | Storage and connector credentials (via API) |
| `.sentinel/harness.env` | `SENTINEL_VAULT_PASSPHRASE` for systemd (example pattern) |
| `.env` | API token + client URL only |
| `sentinel.yaml` | Project identity (git) |

Production harness needs **`SENTINEL_VAULT_PASSPHRASE`** (env or config) at start or vault stays off.

---

## Key API routes (agents)

| Area | Routes |
|------|--------|
| Health / config | `GET /hl`, `GET /api/config` |
| Storage | `GET/POST/PUT/DELETE /st`, `POST /st/{id}/test` |
| Backups | `GET/POST/PUT/DELETE /bk/plans`, `POST /bk/plans/{id}/run`, `GET /bk/runs` |
| Flows | `GET /fl`, `POST /fl/{id}/run` |
| Kits reload | `POST /hl/reload` |

Full reference: harness `docs/01-API-REFERENCE.md`, `docs/11-STORAGE.md`, `system-specs/api.yaml` (see `spec_ref` on `GET /hl`).

---

## Extracted Procedures (Skills + Glob Rules)

The multi-step **Agent workflow** and **Common mistakes** checklists, plus detailed twin discipline and flow constraints, have been moved out of this global file:

- `skills/sre-core/SKILL.md` — the full loop, preflight, and pitfalls (paths globs cover `**/*.lua`, `**/*.yaml`, `**/*.md`, root markers, etc.).
- `.claude/rules/skill-twins.md` + `.cursor/rules/skill-twins.md` — the twin read-before-edit rule (activates on `**/*.lua` and kit Lua locations).
- `.claude/rules/flow-constraints.md` — what never belongs in flows (same globs).
- `kits/AGENTS.md` — kit-specific conventions (nested load when inside `kits/...` or any installed kit dir).

This root `AGENTS.md` now contains only stable global facts (layout, runtime surface, vault model, API routes) that truly apply to every SRE context at session start. Everything else loads lazily via directory nesting or explicit path-glob matches.
