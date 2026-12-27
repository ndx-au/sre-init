# Project Overhaul Audit — Sentinel `sre-init`

- **Audited UTC:** 2026-12-27T06:00:00Z · **Revision:** `f6704ac8b10fefad3ac061f304aa3c375f1be795` (`main`)
- **Upstream Sentinel Reference:** `../sentinel` (`7989868` built & tested; HEAD `f83e09e` after M9/P24 closure)
- **Normalization Reference:** `ndx-au/ndx-dev-template@27bb818fb465e1d2d8e8fd0b6b6c13b2944a6a2c` (`dotProgress` `64c6d08`), recorded in [G000006](../.progress/general/G000006.normalize-ndx-dev-workflow.md)
- **Viability verdict:** `Pivot / Narrow Scope` — **Rebuild `sre-init` as a lean, M7-native, multi-flavour boilerplate SRE monorepo serving both Sentinel Server (`snprod`/`sndev`) and Sentinel Companion (`snlite`), paired with a unified `--flavour <name>` CLI pathway in `../sentinel`.**

## Executive critique

`sre-init` is currently **100% incompatible with modern NDX Sentinel**. Between `sre-init`'s last commit (`2026-12-14`, `f6704ac`) and today (`2026-12-27`), `../sentinel` completed **M7 (Unified Lua Runtime & Capability Consolidation)**, **M8 (Control v2, Edition Split, tri-OS)**, and **M9 (Companion Authority, Trusted C3 Review UI, Lean Native `snlite mcp`)**. Every single assumption baked into `sre-init` — Pattern A/B Lua flows, `md/` and `cn/` directories, `kit.yaml` `events:`, `ctx.secret(...)`, `sentinel.emit(...)`, colocated `*_test.lua` tests, Server-only assumptions, and a 20-page copied operator manual — has been retired upstream.

Empirical testing against freshly built `sndev` and `snlitedev` from `../sentinel@7989868` proves this unambiguously: **17 of 18 kits fail `sndev sre validate` immediately**, the sole "passing" kit (`sn.tools-http`) passes only vacuously because it has zero `fl/` files (its retired `cn/`/`md/` code is ignored), `sndev sre init --with-local . --starter-kits` aborts with exit code 1, `sndev sre test` executes **0 tests**, and **Companion (`snlite`) has zero CLI pathway to pull `sre-init` at all** (`--with-local` and `--with-bundle` fail as unknown flags, while `--starter-kits` is a silent no-op). Even `../sentinel`'s own `init_test.go` had to invent a fake synthetic generator (`../sentinel/internal/testutil/starter/source.go`) because real `sre-init` broke its tests.

Despite total current bitrot, **retiring `sre-init` would be a mistake**: Sentinel still needs an authoritative, MIT-licensed, Git-backed source of runnable boilerplate SREs and M7 agent skills that `sentinel sre init` and `snlite sre init` can pull without inflating binary size (especially under `snlite`'s 18 MiB budget). The right move is a clean **pivot and scope cut**:
1. Retire the 18 pre-M7 kits, the 20-page duplicated `docs/` manual (superseded by `ndx-au/sentinel-docs` / `docs.ndx-sentinel.com`), and the obsolete pre-M7 qualification roadmap (`P00`–`P05` chasing `v0.3.0`/`v0.5.0`).
2. Reshape `sre-init` into a **manifest-driven multi-flavour boilerplate SRE monorepo** (`flavours/<slug>/` + shared reusable `kits/<ns.name>/` + slim M7-native `skills/`), tagging every flavour with its target edition (`companion`, `server`, or `both`).
3. Coordinate a focused upstream CLI upgrade in `../sentinel` (`internal/sreinit`, `cmd/sentinel`, and `cmd/snlite`) to expose one uniform `--flavour <name>` / `--list-flavours` / `--with-local` / `--ref` pathway across both Server and Companion binaries, eliminating Go-hardcoded profile flags (`--wp-central`, `--wp-edge`) and adding a `git`-free HTTPS archive fallback for desktop Companion users.

> **Astra Consultation Note:** Per the user's request, `ndx-astra-chat` (`gpt-6.3-astra`, effort `low`, read-only) was invoked to debate the mono-repo flavour architecture, but `codex exec` returned `Your workspace is out of credits. Add credits to continue.` No `.chat/` log was created. Once Codex credits are topped up, we can run a quick 2-round `ndx-astra-chat` stress-test on the flavour schema below before locking the roadmap.

## Required fixes (prioritized)

### Blockers

1. **Blocker · Total M7 runtime incompatibility across all 18 kits (`17/18` fail validation, `1/18` vacuous pass).**
   - **Evidence:** Fresh `sndev` (`../sentinel@7989868`) run against all 18 directories under `kits/`:
     - 11 kits fail `flowcatalog.ValidateKits` (`../sentinel/internal/flowcatalog/catalog.go:205-207`) with `fl/<name>.lua: expected return function(ctx)` (`sn.core-agent`, `sn.core-rag`, `sn.eg-itops`, `sn.eg-support`, `sn.example-itops`, `sn.example-support`, `sn.supervisor`, `sn.telemetry`, `sn.wp-central`, `sn.wp-edge`, `sn.wp-preview`).
     - 6 kits fail (`../sentinel/internal/flowcatalog/catalog.go:134-136`) with `kit.yaml: legacy events are retired; declare triggers in fl/<name>.yaml` (`kits/sn.eg-business-invoice-tracker/kit.yaml:8`, `kits/sn.eg-content-feedback-summary/kit.yaml:8`, `kits/sn.eg-ops-health-monitor/kit.yaml:65`, `kits/sn.eg-rag-chat/kit.yaml:13`, `kits/sn.eg-rag-multimodal/kit.yaml:12`, `kits/sn.eg-sales-lead-capture/kit.yaml:8`).
     - 1 kit (`sn.tools-http`) passes only because `kits/sn.tools-http/` contains no `fl/` directory; its code sits in retired `cn/` and `md/` directories ignored by `../sentinel/internal/flowcatalog/files.go:116`.
     - Zero kits have `lib/`, `test/`, or `fl/*.yaml` sidecars (`0` found across `kits/`).
     - `sndev sre init -p . --with-local "$REPO" --starter-kits -n` exits `1` (`Error: incompatible sre-init starter kits: sn.core-agent: fl/assistant.lua: expected return function(ctx)`).
   - **Fix:** Replace legacy kits with clean M7-native kits (`return function(ctx)`, `lib/*.lua`, `fl/*.yaml` sidecars, opaque `sn.secret.ref`, `test/*.yaml` + `test/*_test.lua`) and drop redundant/stub kits.

2. **Blocker · `sre test` discovers and executes 0 tests; qualification scripts are broken.**
   - **Evidence:** Running `sndev sre test -p .` on an installed `core` bundle outputs `Passed 0 tests` because all 32 flow tests and module tests sit in `fl/*_test.lua`, `md/*_test.lua`, and `cn/*_test.lua` rather than `test/*_test.lua` / `test/*.yaml`. Additionally:
     - `scripts/check-install.py:41` crashes on `core` validation against current `sndev` (`EXIT=1`).
     - `scripts/qualify.py:15` parses legacy `^Tests: (\d+) passed, (\d+) failed, (\d+) skipped$`, whereas M7 `sndev sre test` outputs `Passed N tests`.
     - `scripts/qualify.py:14` and `SUPPORT.md:3-9` pin pre-M7 `v0.3.0` / `v0.5.0` and `manifest.yaml:2` declares `requires_harness: ">=0.3.0"`.
   - **Fix:** Move tests to M7 `test/*.yaml` + `test/*_test.lua`, rewrite `scripts/catalog.py` / `scripts/check-install.py` / `scripts/qualify.py` to validate flavours against current `sndev` and `snlitedev` (including non-zero test count assertions and known-bad controls), and bump `requires_harness` to the first M7+ release contract.

3. **Blocker · Companion (`snlite`) has ZERO CLI pathway to pull `sre-init` (upstream `../sentinel` dependency).**
   - **Evidence:** Inspected `../sentinel/cmd/snlite/main.go:55-61, 100-103, 272-304` and tested `snlitedev`:
     - `snlitedev sre init -p . --with-local "$REPO"` → `unknown flag: --with-local` (`EXIT=1`).
     - `snlitedev sre init -p . --with-bundle core` → `unknown flag: --with-bundle` (`EXIT=1`).
     - `snlitedev sre init -p . --starter-kits` → silent no-op (flag registered as a dummy boolean at `cmd/snlite/main.go:59-61`; writes only `kits: []` in `sentinel.yaml` and zero kits).
     - Meanwhile `../sentinel/cmd/snlite/deps_test.go:16-41` confirms `internal/sreinit` is **not** forbidden (it imports only Go stdlib + `gopkg.in/yaml.v3`, which `cmd/snlite` already imports).
   - **Fix (coordinated PR in `../sentinel`):** Wire `internal/sreinit` into `cmd/snlite/main.go` with `--flavour <name>`, `--list-flavours`, `--with-local`, and `--ref`, enforcing `edition` compatibility (`companion`/`both` only) and `flowcatalog.ValidateKits` before finalizing.

4. **Blocker · Server CLI init pathway cannot select full SRE flavours and embeds stale overrides (`../sentinel` dependency).**
   - **Evidence:** Inspected `../sentinel/cmd/sentinel/commands/init.go`, `init_scaffold.go`, `install_helpers.go`, and `../sentinel/internal/sreinit/sreinit.go`:
     - `internal/sreinit/sreinit.go:17-18` pins `DefaultRef = "v0.4.0"` (pre-M7).
     - `internal/sreinit` can only copy `kits/<name>` + `skills/` (`InstallKits`, `InstallBundle`); it has no flavour/boilerplate installer for flavour-specific `sentinel.yaml`, `shared/`, `README.md`, or companion/compose files.
     - `init.go:33-34, 342-377, 419-467` hardcode `--wp-central` and `--wp-edge` boolean flags, `sentinel.yaml` generation, `docker-compose.wp-central.yaml`, and `_data/wp-edge-kit/` in Go.
     - `install_helpers.go:24-58` hardcodes the 4 legacy bundle specs (`core`, `examples`, `wp-central`, `wp-edge`), so `sentinel sre bundle list` ignores newly added manifest entries when offline.
     - `init_scaffold.go:24-40` (`loadScaffoldFile`) and `init_scaffold.go:121-138` (`writeSREReadme`) prioritize stale embedded `../sentinel/internal/static/sre-init/{README.md,CLAUDE.md,AGENTS.md}` over the `sre-init` checkout, causing 9 unresolved `docs/*.md` / `manifest.yaml` links in every freshly scaffolded project (`scripts/check-install.py` output).
     - `install_helpers.go:220-231` (`installBundleFallback`) skips `flowcatalog.ValidateKits` and copies `skills/` to `projectRoot/.claude/skills/` rather than `repoRoot/.claude/skills/` in subfolder SREs (inconsistent with `init.go:392`).
   - **Fix (coordinated PR in `../sentinel`):** Extend `internal/sreinit` with `InstallFlavour(...)` + pure-stdlib GitHub tarball fallback (for hosts without `git`), add `--flavour <name>` / `--list-flavours` / `--ref` to `sentinel sre init` (aliasing `--wp-central`/`--wp-edge` if retained), let flavours supply their own `README.md`/`sentinel.yaml`/`shared/`, and bump `DefaultRef` once `sre-init` cuts its M7 release tag.

### Major

5. **Major · Agent skills and `.claude/rules/` / `.cursor/rules/` actively poison AI agents with retired pre-M7 APIs.**
   - **Evidence:**
     - `skills/sre-lua/SKILL.md:20-76, 95-115, 224-239` teaches Pattern A (`setup/main/cleanup/failed`), Pattern B (`return { run = ... }`), `ctx.secret(...)`, `sentinel.emit(...)`, `sn.cn.*`, `sn.md.*`, `ns-name:flow`, and `md/`/`cn/` directories.
     - `skills/sre-triggers/SKILL.md:19-195` teaches Lua global `triggers = { cron(...) }` and `events.yaml` instead of `fl/<name>.yaml` sidecars.
     - `.claude/rules/flow-constraints.md:13-16`, `.claude/rules/skill-twins.md:7-16`, `.claude/rules/kit-yaml.md:14`, and their duplicates in `.cursor/rules/` enforce retired `ctx.secret`, Pattern A/B, `md/`, `cn/`, and `ns-name:flow`.
     - `kits/AGENTS.md:10, 16, 28` teaches `md/`, `cn/`, `ctx.secret`, and `ns-name:flow`.
     - `skills/sre-core/SKILL.md` and `AGENT-REFERENCE.md` describe only the legacy Server HTTP API (`/api/config`, `/st`, `/bk`, `/fl`) and omit Control v2 (`/v2/*`), Companion (`snlite`), `snlite mcp`, C3 proposals, and `outbound.origins`.
     - `skills/sre-init/SKILL.md:4` still references the old org `ndx-video/sre-init`.
   - **Fix:** Rewrite `skills/` and `.claude/rules/` to the M7/M8/M9 contract (concise, zero contradiction with `sentinel-docs/skills/` and `sentinel-integrations/skills/crystallize/`), and drop stale `.cursor/rules/` duplicates if superseded by root `AGENTS.md` + `.claude/rules/`.

6. **Major · Stale 20-file `docs/` operator manual duplicates `ndx-au/sentinel-docs` (`docs.ndx-sentinel.com`).**
   - **Evidence:** `docs/` contains 20 markdown files (`docs/writing-flows.md`, `docs/cli.md`, `docs/concepts.md`, `docs/http-api.md`, etc.) documenting retired commands (`sentinel sre connector new`, `sentinel sre module new`, `sentinel run sn-core-agent:hello`, `docs/cli.md:73-88`). Meanwhile `../sentinel-docs` was already rewritten for M7+ in `ndx-ste` flavored STE (`61ffc54`, Dec 2026) and serves live at `https://docs.ndx-sentinel.com`.
   - **Fix:** Remove the duplicated Sentinel product manual from `sre-init/docs/`, keep only `sre-init`-specific documentation (`docs/flavours.md`, `docs/decisions/`, `docs/overhaul-audit.md`), and link directly to `https://docs.ndx-sentinel.com` for harness/Lua/CLI docs.

7. **Major · Obsolete active roadmap, retained fix ledgers, and 8 stale open GitHub issues.**
   - **Evidence:** `ROADMAP.md`, `ROADMAP.state.json`, `full-auto-exit.md`, `phase-fix-P01.md`–`phase-fix-P05.md`, and open issues `#6, #7, #10, #11, #13, #14, #17, #20` are all blocked on pre-M7 Sentinel `v0.3.0` (`B01`) and pre-M7 WordPress replay qualification. Continuing that roadmap would waste work qualifying a retired runtime.
   - **Fix:** Explicitly supersede/retire the pre-M7 roadmap and close or supersede the 8 obsolete issues once the user approves the new direction.

### Minor

8. **Minor · `.github/workflows/catalog.yml` only checks YAML syntax and legacy 13+5 kit counts.**
   - **Evidence:** `.github/workflows/catalog.yml:17-18` runs `scripts/catalog.py`, which hardcodes `(13, 5)` counts (`scripts/catalog.py:19`) and never validates Lua syntax, `return function(ctx)` AST shape, `fl/*.yaml` sidecar schemas, or `test/` presence.
   - **Fix:** Replace with flavour-schema + M7 structural lint in public CI (and optional Sentinel binary validation matrix when binaries are available).

9. **Minor · `.chat/` is not in `.gitignore`.**
   - **Evidence:** `.gitignore` lists only `LOCAL.md` and `__pycache__/`. Future `ndx-astra-chat` logs under `.chat/` could be accidentally staged if not ignored.
   - **Fix:** Keep private `.chat/` logs untracked (or add `.chat/` to `.gitignore` if the maintainer wants it ignored by default).

## Viability & external ecosystem research

### Functional domain
`sre-init` is the **public starter-project catalog and boilerplate template registry** for NDX Sentinel Runtime Environments (SREs), consumed by `sentinel sre init` (Server) and `snlite sre init` (Companion) to bootstrap runnable, tested, Git-backed Lua/YAML projects and AI agent skills.

### Build vs. adopt comparison

| Peer / Pattern | Strength, deployment & cost model | Assessment for `sre-init` |
|---|---|---|
| [**Copier**](https://github.com/copier-org/copier) (MIT, Python) | Mature YAML + Jinja2 + Git-tag scaffolder with `_subdirectory` isolation and `.copier-answers.yml` three-way template updates. | **Do not make mandatory for `sre init`.** Adding Python + Copier as a runtime prerequisite breaks Sentinel's single-binary zero-dependency UX (especially for Companion desktop users). Keep Copier only as an *optional* external upgrade helper for teams wanting three-way template merges; borrow its `_subdirectory` separation and provenance file idea (`.sentinel-template.yaml` / `sentinel.yaml` metadata). |
| [**Cloudflare C3 / `cloudflare/templates`**](https://github.com/cloudflare/templates) & [**`vercel/examples`**](https://github.com/vercel/examples) | Single **template monorepo** driven by a central manifest mapping CLI `--template <slug>` arguments to subdirectories; CLI fetches dynamically without hardcoding templates in the CLI binary. | **Adopt this exact pattern.** A single manifest-driven monorepo (`flavours/<slug>/` + central `manifest.yaml`) lets Sentinel add, evolve, or deprecate SRE flavours without shipping new Go flags or binary releases. |
| [**Degit / Tiged**](https://github.com/tiged/tiged) (MIT, Node) | Zero-`.git` archive extraction of a single subdirectory from a GitHub monorepo via tarball download. | **Borrow the transport mechanism in Go.** Implementing a ~80-line pure-stdlib `net/http` + `archive/tar` + `compress/gzip` tarball fetcher inside `internal/sreinit` removes the hard `git` CLI dependency for Companion users while keeping `snlite` under 18 MiB. |
| **Separate repo per SRE flavour** (e.g., `sre-init-companion`, `sre-init-fcms`, `sre-init-wp`) | Independent tag streams per flavour. | **Reject.** Fragments versioning, duplicates shared M7 skills/kits/CI, complicates `internal/sreinit` URL resolution, and guarantees uneven rot whenever Sentinel updates its Lua runtime. |

### Architectural recommendation: Multi-flavour boilerplate SRE monorepo

**Verdict: YES — convert `sre-init` into a single, lean, manifest-driven multi-flavour boilerplate SRE monorepo, chosen via a CLI switch taking an argument (`--flavour <name>`, with `--flavor` alias) in BOTH `sentinel` and `snlite`.**

#### Why a two-layer monorepo beats both flat bundles and separate repos
- **Eliminates Go hardcoding in `../sentinel`:** Today, every SRE archetype that needs custom `sentinel.yaml`, `shared/`, or compose files forces new Go flags (`--wp-central`, `--wp-edge`) and Go string builders (`init.go:342-377`). Moving flavour definitions into `sre-init/flavours/<slug>/` + `manifest.yaml` makes Sentinel's CLI completely data-driven.
- **Prevents copy-paste rot across flavours:** Keep reusable M7 kits in `kits/<ns.name>/` and reusable skills in `skills/<name>/` (single source of truth). Each `flavours/<slug>/` directory holds **only** the flavour-specific boilerplate (`sentinel.yaml`, `README.md`, `AGENTS.md`, optional `shared/`, optional `docker-compose.yaml`, optional flavour-only kit), while `manifest.yaml` composes shared `kits:` and `skills:` into the flavour.
- **Enforces Companion vs. Server edition safety declaratively:** Each flavour declares `edition: companion | server | both` (plus `requires_harness`). `snlite` refuses `edition: server` flavours cleanly before writing any files; `sentinel` can scaffold all flavours.

#### Proposed monorepo layout & `manifest.yaml` v2 schema

```text
sre-init/
  manifest.yaml                 # schema_version: 2, flavours:, bundles: (compat), kits
  flavours/
    bare/                       # edition: both — minimal sentinel.yaml, shared/, test/, AGENTS.md
    companion/                  # edition: companion — Yin-Yang snlite starter (outbound.origins, snlite mcp guide, sample agent.starter kit)
    server-ops/                 # edition: server — cron/webhook/event fl/*.yaml sidecars, sn.http + sn.secret.ref, sn.db, mesh export stub
    fcms/                       # edition: server — File CMS site starter (ct/, tp/, pg/, pb/, git-sync)
    # Optional (only if retained and ported to M7):
    # wp-central/               # edition: server — M7-ported sn.wp-central + sn.wp-preview + compose
    # wp-edge/                  # edition: server — M7-ported sn.wp-edge
  kits/                         # Single-source-of-truth reusable M7 kits (fl/*.lua, fl/*.yaml, lib/, test/)
  skills/                       # Slim M7-native SRE agent skills (no overlap with sentinel-docs/skills)
  scripts/                      # Flavour validator & Sentinel/snlite E2E test matrix
```

```yaml
schema_version: 2
version: "2.0.0"
requires_harness: ">=0.6.0" # First M7+ release

flavours:
  bare:
    edition: both
    description: Minimal empty SRE with M7 layout and agent guidance
    path: flavours/bare
    kits: []
    skills: [sre-core, sre-lua]
  companion:
    edition: companion
    description: Personal Yin-Yang Companion SRE for snlite + AI harnesses (MCP / Control v2)
    path: flavours/companion
    kits: [agent.starter]
    skills: [sre-core, sre-lua, sre-companion]
  server-ops:
    edition: server
    description: Server automation SRE with cron, webhook, event sidecars and SQLite/HTTP starter kit
    path: flavours/server-ops
    kits: [sn.ops-starter]
    skills: [sre-core, sre-lua, sre-triggers, sre-config]
  fcms:
    edition: server
    description: File CMS website SRE with Markdown content, templates, and git-sync
    path: flavours/fcms
    kits: [sn.fcms-site]
    skills: [sre-core, sre-lua, sre-fcms]
```

#### Unified CLI pathway in `../sentinel` (Server + Companion)

| Command | Server (`sentinel` / `snprod` / `sndev`) | Companion (`snlite` / `snlitedev`) |
|---|---|---|
| List flavours from manifest | `sentinel sre init --list-flavours` | `snlite -p . sre init --list-flavours` (shows `companion`/`both` first, marks `server`-only) |
| Init chosen flavour (remote) | `sentinel sre init -p . --flavour server-ops` | `snlite -p . sre init --flavour companion` |
| Init from local checkout | `sentinel sre init -p . --flavour fcms --with-local ../sre-init` | `snlite -p . sre init --flavour companion --with-local ../sre-init` |
| Pin tag/branch | `--ref v2.0.0` (or `SENTINEL_SRE_INIT_REF`) | `--ref v2.0.0` (or `SENTINEL_SRE_INIT_REF`) |
| Edition safety | Allows `both`, `server`, `companion` | Fails closed on `server`-only flavours (`edition: server`) |
| Transport | `--with-local` → env → sibling `../sre-init` → `git clone --depth 1` → pure-Go GitHub `.tar.gz` fallback | Identical shared `internal/sreinit` (zero forbidden imports, zero `git` requirement when tarball fallback is used) |
| Post-copy gate | `flowcatalog.ValidateKits` before finalizing | `flowcatalog.ValidateKits` before finalizing |

## Capability & quality gaps

- **P0 · Zero M7 / Companion coverage:** Neither `snlite` workflows (Control v2 proposals, `outbound.origins`, `snlite mcp`, `agent.*` namespace) nor M7 Lua patterns (`return function(ctx)`, `fl/*.yaml`, `lib/`, `shared/`, `sn.secret.ref`, `test/*.yaml`) exist anywhere in `sre-init`.
- **P0 · Cross-repo contract drift (`sentinel` ↔ `sre-init`):** `../sentinel` embeds stale `internal/static/sre-init/*`, pins `DefaultRef = "v0.4.0"`, hardcodes bundle names in `install_helpers.go`, and tests against synthetic `internal/testutil/starter` instead of real `sre-init` fixtures.
- **P1 · Docs & skills fragmentation across three repos:** Agent skills are currently split across `sre-init/skills/` (9 pre-M7 skills), `sentinel-docs/skills/` (5 ops skills), and `sentinel-integrations/skills/` (`crystallize`). Clear ownership boundaries are needed so skills don't contradict each other.
- **P1 · No `git`-free fetch path for non-technical Companion users:** `internal/sreinit/sreinit.go:73` requires the `git` binary when cloning remotely.
- **P2 · WordPress kits ownership decision:** `sn.wp-central`, `sn.wp-preview`, and `sn.wp-edge` represent ~45% of the repo's maintenance surface and all of its prior full-auto friction, yet remain pre-M7 and unverified against current Sentinel. Decide explicitly whether to port them to M7 flavours or retire/archive them to a separate WordPress phase.

## Low-hanging fruit (highest ROI first)

1. **Half a day · Prune dead weight and stop agent poisoning:** Delete duplicated pre-M7 `docs/` manual pages (link to `docs.ndx-sentinel.com`), fix `ndx-video/sre-init` reference, and mark legacy `kits/` + `skills/` clearly deprecated (or move to a fresh M7 baseline) so no agent copies retired Pattern A/`ctx.secret` code.
2. **One day · Define `manifest.yaml` v2 + `flavours/` schema and upgrade `scripts/catalog.py`:** Enforce M7 structural rules (`fl/*.lua` ends in `return function(ctx)`, no `md/`/`cn/`, no `kit.yaml` `events:`, `test/*.yaml` or `test/*_test.lua` present, edition tags valid) in public GitHub Actions CI without needing a licensed binary.
3. **One–two days · Ship the shared `--flavour <name>` pathway in `../sentinel` (`internal/sreinit` + `cmd/sentinel` + `cmd/snlite`):** Unlocks `snlite -p . sre init --flavour companion` and `sentinel -p . sre init --flavour <name>` in one shared package with zero `snlite` forbidden-import violations and tarball fallback.
4. **Two days · Author the 3–4 core M7 flavours (`bare`, `companion`, `server-ops`, `fcms`) with real `test/*.yaml` + `test/*_test.lua` suites:** Verify every flavour end-to-end with both `sndev` and `snlitedev` (`sre init --flavour ...` → `sre validate` → `sre test` with non-zero test counts and known-bad controls).

## Diagnostic record

Audited on `2026-12-27` in isolated temp workspace `/mnt/build/job.ZLPH8YYE` using freshly compiled `sndev` (`sentinel version v0.1.1-dev`) and `snlitedev` (`product: companion`, `build: dev`) from `../sentinel@7989868` (with `sre-init` at `f6704ac`):

| Check | Command / Scope | Observed Result |
|---|---|---|
| Public catalog check | `uv run --with PyYAML==6.0.3 python3 scripts/catalog.py` | Exit `0` (checks only legacy 13+5 kit count, YAML parse, and `.lua.md` presence; misses all M7 breakage) |
| Server starter-kits init | `sndev sre init -p . --with-local "$REPO" --starter-kits -n` | **FAIL (exit 1):** `Error: incompatible sre-init starter kits: sn.core-agent: fl/assistant.lua: expected return function(ctx)` |
| Server core bundle init + validate | `sndev sre init -p . --with-local "$REPO" --with-bundle core -n` then `sndev sre validate -p .` | Init copies files (no pre-check); `validate` **FAILS (exit 1):** `sn.core-agent: fl/assistant.lua: expected return function(ctx)` |
| Server per-kit validation (all 18 kits) | `sndev sre validate <kit> -p .` across all 18 `kits/*` | **17 FAIL, 1 vacuous PASS** (`sn.tools-http` has zero `fl/` files; 11 fail `expected return function(ctx)`, 6 fail `kit.yaml: legacy events are retired`) |
| Server test suite on installed core | `sndev sre test -p .` | **`Passed 0 tests`** (all tests live in retired `fl/*_test.lua` / `md/*_test.lua`) |
| Install script on current `sndev` | `python3 scripts/check-install.py --sentinel "$SNDEV"` | **FAIL (exit 1)** on `core` validation; `bare` reports 9 unresolved links from stale embedded `README.md` |
| Companion init pathways | `snlitedev sre init -p . --with-local ...`, `--with-bundle core`, `--starter-kits` | `--with-local` & `--with-bundle`: **FAIL (exit 1, unknown flag)**; `--starter-kits`: **silent no-op** (`kits: []`, 0 kits) |

## Proposed upgrade themes (for roadmap planning)

- **M0 (P00–P01) — Contract, Flavour Schema & Repo Reset:** Finalize ADR 0003 (multi-flavour monorepo schema, edition rules, skill ownership boundary vs `sentinel-docs`/`sentinel-integrations`, and WordPress disposition), retire pre-M7 kits/docs/issues, implement `manifest.yaml` v2 and M7 static CI checks.
- **M1 (P02) — Upstream Sentinel CLI Flavour Pathway (`../sentinel`):** Coordinate `internal/sreinit` v2 (`InstallFlavour`, edition enforcement, tarball fallback, `flowcatalog.ValidateKits` gate) and wire `--flavour <name>` / `--list-flavours` / `--with-local` / `--ref` into **both** `cmd/sentinel` and `cmd/snlite`, removing stale embedded `README.md` overrides.
- **M2 (P03–P04) — Core M7 Flavours & Skills (`bare`, `companion`, `server-ops`, `fcms`):** Build and qualify the core M7 flavours, shared reusable kits, and rewritten M7/M8/M9 agent skills end-to-end on both `sndev` and `snlitedev` (including Yin-Yang Companion flow/MCP smoke tests and known-bad controls).
- **M3 (P05, Optional / Decision-Gated) — WordPress M7 Flavour Migration or Retirement:** Either port `wp-central`/`wp-preview`/`wp-edge` to M7 flavours (`flavours/wp-central`, `flavours/wp-edge`) and remove Go-hardcoded `--wp-*` generators, or formally retire WordPress kits from `sre-init`.
