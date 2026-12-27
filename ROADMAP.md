# Sentinel `sre-init` Roadmap (v2 — M7+ Multi-Flavour Boilerplate SRE Monorepo)

Plan revision 2 · 2026-12-27 · Based on the [overhaul audit](docs/overhaul-audit.md) at `f6704ac` against `../sentinel` (`7989868`/`f83e09e`, M7–M9).

**Delivery** — See the workslice mappings in each phase and [live issue snapshot](ROADMAP.state.json). Product intent is defined by [docs/overhaul-audit.md](docs/overhaul-audit.md), [README.md](README.md), and [ADR 0003](docs/decisions/0003-multi-flavour-monorepo.md) (authored in `P00`). This roadmap supersedes the retired pre-M7 v1 plan (`#1`–`#20`).

## Milestones

| Milestone | Operator outcome | Release decision and external qualification |
|---|---|---|
| **M0 — Flavour contract, repo reset & static CI** | Maintainers and CI enforce an unambiguous M7+ `manifest.yaml` v2 contract with zero legacy pre-M7 kit/doc/skill rot. | `P00` must pass `PHASE_CLEAN` with green public GitHub Actions CI (`catalog.yml`) and all static known-bad controls passing. |
| **M1 — Unified Sentinel CLI `--flavour` pathway (`../sentinel`)** | Both Sentinel Server (`sentinel`/`sndev`) and Sentinel Companion (`snlite`/`snlitedev`) can list and initialize SRE flavours from `sre-init` via `--flavour <name>`, `--with-local`, and `--ref` (with edition safety and `git`-free tarball fallback). | `P01` must pass `PHASE_CLEAN` on an isolated branch/PR in `ndx-au/sentinel` with all Go unit tests, `TestSnliteForbiddenImports`, `TestSnliteRejectsBeforeListen`, and stripped `snlite` binary budget (`<= 18 MiB`) green. |
| **M2 — Core M7 flavours, skills & cross-edition qualification** | Operators and AI agents can scaffold, validate, and test 4 runnable M7 flavours (`bare`, `companion`, `server-ops`, `fcms`) and M7/M8/M9 agent skills on both `sndev` and `snlitedev`. | `P02` and `P03` must pass `PHASE_CLEAN` with live `sndev` + `snlitedev` qualification across all 4 flavours, non-zero deterministic test counts, edition-guard controls, and green hosted CI. |

### Exclusions (explicitly deferred)

- **WordPress flavours (`wp-central`, `wp-preview`, `wp-edge`):** Retired from the M7 baseline catalog; deferred until explicitly prioritized in a future milestone requiring a dedicated M7 port and live WordPress/MariaDB trial.
- **Duplicated Sentinel harness docs (`docs/` 20-file manual):** Retired in favor of authoritative `ndx-au/sentinel-docs` (`https://docs.ndx-sentinel.com`).
- **Pre-M7 harness compatibility (`v0.3.0`–`v0.5.0`):** Dropped; v2 targets M7+ (`flowcatalog`/`flowrun`/`flowtest`, Control v2, Server & Companion).
- **Mandatory third-party scaffolders (Copier/Python):** `sre init` remains pure-Go single-binary zero-dependency across Server and Companion.

## Verification and ownership

Follow [AGENTS.md](AGENTS.md) and the [workslice template](.github/ISSUE_TEMPLATE/workslice.md). Every decisive gate runs the passing case and each **known-bad control** in isolated temporary workspaces under `/mnt/build/`. An independent reviewer verifies every phase via `ndx-verify-phase` before marking it `PHASE_CLEAN`.

## Phases

### P00 — Flavour contract, repo reset, and M7 static CI

**M0 · Entry** — No predecessor. Covers audit blockers 1–2 and majors 5–8.

Author ADR 0003 (`docs/decisions/0003-multi-flavour-monorepo.md`), retire legacy pre-M7 kits, duplicated 20-file `docs/` manual, legacy WP/upgrade scripts, and stale `.cursor/rules/`. Establish `manifest.yaml` (`schema_version: 2`, `version: "2.0.0"`, `requires_harness: ">=0.6.0"`), rewrite `README.md`, `AGENT-REFERENCE.md`, `kits/AGENTS.md`, and `.claude/rules/` for M7+, and upgrade `scripts/catalog.py` + `.github/workflows/catalog.yml` to enforce M7 AST/structural invariants and `--controls` self-tests.

- **Exit** — ADR 0003 exists and defines `manifest.yaml` v2, two-layer layout (`flavours/` + `kits/` + `skills/`), edition rules, and skill ownership. All legacy pre-M7 kits and duplicated `docs/` pages are retired. `python3 scripts/catalog.py --controls` exits `0` on the repo schema and rejects every seeded known-bad fixture. Hosted/local CI workflow matches `scripts/catalog.py`.
- **Known-bad controls** — (1) `fl/*.lua` not ending with `return function(ctx)`, (2) legacy `md/` or `cn/` directory or `kit.yaml` `events:`, (3) retired API usage (`ctx.secret`, `sentinel.emit`, `sn.cn.`, `sn.md.`), (4) missing `.lua.md` twin or missing `test/` suite, (5) invalid flavour `edition` or unknown kit/skill reference in `manifest.yaml`. Each control must fail `scripts/catalog.py` with a distinct diagnostic.

**Workslice mappings**

| Slice | Title | Requires |
|---|---|---|
| [P00-S01](https://github.com/ndx-au/sre-init/issues/21) | Author ADR 0003, retire pre-M7 catalog, and establish manifest.yaml v2 | None |
| [P00-S02](https://github.com/ndx-au/sre-init/issues/22) | Upgrade scripts/catalog.py and public CI for M7 static invariants and controls | `P00-S01` |
| [P00-S03](https://github.com/ndx-au/sre-init/issues/23) | Independently verify P00 exit gates | `P00-S01`, `P00-S02` |

### P01 — Unified `--flavour` CLI pathway in `../sentinel` (Server & Companion)

**M1 · Entry** — `P00` contract (`manifest.yaml` v2 schema in ADR 0003) established. Runs in an isolated Git worktree of `../sentinel` (`feat/sre-init-flavours`) so active `../sentinel/main` work is never disturbed. Covers audit blockers 3–4.

Extend `../sentinel/internal/sreinit` to parse `manifest.yaml` v2 (`flavours:` with `edition`, `path`, `kits`, `skills`, preserving v1 `bundles:` fallback), implement `ListFlavours` and `InstallFlavour` (with edition safety, `flowcatalog.ValidateKits` pre-commit check, and pure-Go GitHub `.tar.gz` fallback when `git` is absent), and wire `--flavour <name>` (alias `--flavor`), `--list-flavours`, `--with-local <path>`, and `--ref <ref>` into **both** `cmd/sentinel` (Server) and `cmd/snlite` (Companion). Ensure flavour-provided `README.md` / `sentinel.yaml` are not shadowed by stale `internal/static/sre-init/` files. Push branch and open PR on `ndx-au/sentinel`.

- **Exit** — `go test ./internal/sreinit/... ./cmd/snlite/... ./cmd/sentinel/commands/...` passes with 0 failures and 0 skips on the isolated worktree. `TestSnliteForbiddenImports` and `TestSnliteRejectsBeforeListen` pass. Stripped `snlite` (`CGO_ENABLED=0`) remains `<= 18 MiB`. Freshly built `sndev` and `snlitedev` support `--list-flavours`, `--flavour`, `--with-local`, and `--ref`. PR is pushed to `ndx-au/sentinel`.
- **Known-bad controls** — (1) `snlite -p . sre init --flavour server-ops` rejected with edition error before writing project files, (2) unknown `--flavour nonexistent` exits non-zero on both binaries, (3) flavour containing a broken Lua flow (`function main()`) is rejected by `flowcatalog.ValidateKits`, (4) bad `--ref nonexistent-ref` fails cleanly without leaving partial files.

**Workslice mappings**

| Slice | Title | Requires |
|---|---|---|
| [P01-S01](https://github.com/ndx-au/sre-init/issues/24) | Extend sentinel internal/sreinit for v2 flavours, edition guards, and tarball fallback | `P00-S03` |
| [P01-S02](https://github.com/ndx-au/sre-init/issues/25) | Wire --flavour CLI pathway into sentinel Server and snlite Companion and open PR | `P01-S01` |
| [P01-S03](https://github.com/ndx-au/sre-init/issues/26) | Independently verify P01 exit gates | `P01-S01`, `P01-S02` |

### P02 — Core M7 flavours, shared kits, and M7/M8/M9 agent skills

**M2 · Entry** — `P00` `PHASE_CLEAN`. May execute in parallel with `P01` across disjoint tracks (`bare`+`companion`, `server-ops`+`fcms`, and `skills/`). Covers audit blockers 1–2 and major 5.

Author the 4 core M7 flavours (`flavours/bare`, `flavours/companion`, `flavours/server-ops`, `flavours/fcms`), 3 single-source-of-truth M7 starter kits (`kits/agent.starter`, `kits/sn.ops-starter`, `kits/sn.fcms-site`) with full `fl/*.lua`, `fl/*.yaml` sidecars, `lib/*.lua`, `*.lua.md` twins, `test/*.yaml` fixtures, and `test/*_test.lua` unit tests, plus 6 rewritten M7/M8/M9 agent skills (`sre-core`, `sre-lua`, `sre-triggers`, `sre-config`, `sre-companion`, `sre-fcms`).

- **Exit** — All 4 flavours, 3 kits, and 6 skills conform to ADR 0003 and pass `python3 scripts/catalog.py --controls` with 0 errors. Every kit has `lib/`, `fl/*.lua` returning `function(ctx)`, `*.lua.md` twins, and both `test/*.yaml` and `test/*_test.lua` suites. Zero retired pre-M7 API references remain in `kits/`, `flavours/`, `skills/`, or `.claude/rules/`.
- **Known-bad controls** — Seed each `catalog.py` control against the populated tree (broken flow signature, retired `ctx.secret`, missing twin, missing test, invalid flavour kit ref) and confirm immediate detection.

**Workslice mappings**

| Slice | Title | Requires |
|---|---|---|
| [P02-S01](https://github.com/ndx-au/sre-init/issues/27) | Author bare and companion flavours with M7 agent.starter kit | `P00-S03` |
| [P02-S02](https://github.com/ndx-au/sre-init/issues/28) | Author server-ops and fcms flavours with M7 sn.ops-starter and sn.fcms-site kits | `P00-S03` |
| [P02-S03](https://github.com/ndx-au/sre-init/issues/29) | Rewrite M7/M8/M9 agent skills and retire pre-M7 skills | `P00-S03` |
| [P02-S04](https://github.com/ndx-au/sre-init/issues/30) | Independently verify P02 exit gates | `P02-S01`, `P02-S02`, `P02-S03` |

### P03 — Live cross-edition qualification (`sndev` & `snlitedev`) and release readiness

**M2 · Entry** — `P01` and `P02` `PHASE_CLEAN`. Covers audit blockers 1–4 and release qualification.

Rewrite `scripts/check-install.py` and `scripts/qualify.py` for v2 flavours and both Sentinel editions. Build fresh `sndev` and `snlitedev` from `P01`'s verified branch into `/mnt/build/`, run full clean-room init → validate → test → link/skill checks for all 4 flavours on `sndev` and `bare`+`companion` on `snlitedev` (including `snlitedev audit`), execute all known-bad controls, update `SUPPORT.md` and `README.md` with observed evidence, verify clean public-repo hygiene, and confirm green hosted GitHub Actions CI on `main`.

- **Exit** — `scripts/check-install.py --controls --sndev <bin> --snlite <bin>` and `scripts/qualify.py --sndev <bin> --snlite <bin>` exit `0`: all 4 flavours install, validate with 0 errors/warnings, resolve all links/skills, and pass non-zero deterministic tests (`agent.starter`, `sn.ops-starter`, `sn.fcms-site`); `snlitedev` installs, validates, tests, and audits `bare` and `companion` cleanly; all known-bad controls fail for their expected reasons; hosted GitHub Actions `catalog.yml` is green on `main`.
- **Known-bad controls** — (1) `snlitedev` rejects `server-ops` and `fcms` (`edition: server`), (2) unknown flavour rejected on both binaries, (3) seeded failing assertion in `test/*.yaml` fails `sre test`, (4) seeded pre-M7 flow fails `sre init` / `sre validate`, (5) seeded broken Markdown link in a flavour README fails `check-install.py`.

**Workslice mappings**

| Slice | Title | Requires |
|---|---|---|
| [P03-S01](https://github.com/ndx-au/sre-init/issues/31) | Rewrite check-install.py and qualify.py for v2 flavours across Server and Companion | `P01-S03`, `P02-S04` |
| [P03-S02](https://github.com/ndx-au/sre-init/issues/32) | Run live cross-edition qualification, update SUPPORT.md/README.md, and verify CI | `P03-S01` |
| [P03-S03](https://github.com/ndx-au/sre-init/issues/33) | Independently verify P03 exit gates | `P03-S01`, `P03-S02` |

---

## Retired v1 Plan History (Pre-M7, Superseded 2026-12-27)

The v1 roadmap (`733980e` → `f6704ac`) targeted pre-M7 Sentinel `v0.3.0`/`v0.5.0` and legacy WordPress/bundle kits (`#1`–`#20`). Closed issues `#1`–`#5`, `#8`–`#9`, `#12`, `#15`–`#16`, `#18`–`#19` remain preserved in GitHub history and `.progress/milestone/M000.001`–`M002.004`. Open issues `#6`, `#7`, `#10`, `#11`, `#13`, `#14`, `#17`, `#20` were closed as `not_planned` (superseded by this v2 overhaul) and legacy `phase-fix-P01.md`–`P05.md` / `full-auto-exit.md` were retired.
