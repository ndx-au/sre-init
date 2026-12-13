# Project Overhaul Audit — Sentinel sre-init

- **Audited UTC:** 2026-12-13T15:04:17Z · **Revision:** `733980eb049cd70f734a89e8da0f0c0aff26405e` (`main`)
- **Viability verdict:** Pivot / Narrow Scope

## Executive critique

Sentinel operators use this MIT catalog to install Lua/YAML automation, agent instructions and examples into projects running a separately licensed harness. The reason to maintain it is a predictable first run against real Sentinel APIs.

Keep core and examples as the qualification baseline. Withdraw the blanket production claim until each profile has evidence. Both WordPress bundles install successfully and then fail validation. Edge can also acknowledge unsuccessful work. Pause new profiles and generic connector development. Give WordPress a separate support decision based on replay correctness and a real central-to-edge trial.

## Required fixes (prioritized)

Paths refer to the audited tree. For reproduction, start in an empty disposable directory with an absolute path to that checkout.

```sh
sentinel sre init -p . --with-local "$SRE_INIT" --with-bundle wp-central -n
sentinel sre validate -p .
sentinel sre test sn.wp-preview -p .
```

1. **Blocker · Replay correctness.** In `kits/sn.wp-edge/fl/reconcile.lua:50–53,85–87,143–144` failed fetches return a status. Lines 185–199 discard it, mark the event processed and advance the cursor. A page fetch error at 175–177 still reaches success at 212–217. This is a code finding. A transient outage could leave stale content after recovery. Stop at the first retryable failure, persist only contiguous successful progress and return a failed result with the sequence. Test a failed middle event, restart, duplicate delivery and subsequent recovery. Require idempotent writes across a crash between write and acknowledgement.
2. **Blocker · WordPress package completeness.** Both bundles at `manifest.yaml:42–48` fail validation. Under `kits/sn.wp-preview/fl/` the validator requires tests for full_sync, preview_fetch and promote_templates. Under `kits/sn.wp-edge/fl/` it requires full_sync, reconcile, sync_health and webhook_ingest tests. Both kit READMEs lack recognized compatibility matrices. Supply meaningful *_test.lua companions and verified feature tables. Require zero validation errors separately for each bundle.
3. **Blocker · Database bindings.** Preview tests report four numeric and two string arguments where query_one expects a table. `kits/sn.wp-preview/md/repository.lua:110,242,268` and the byte-identical Edge file pass scalar values. Bind parameters as tables, review adjacent calls and run both repositories against disposable databases. Edge impact is inferred because its suite aborts earlier.
4. **Major · Test loading and contract drift.** Edge stops at `kits/sn.wp-edge/fl/reconcile.lua:8` calling cron during discovery. Check supported trigger declarations against the runner before changing scheduling. Fourteen Central setups at `kits/sn.wp-central/fl/publish_media_test.lua:27` fail with “package.loaders must be a table”. Use the harness loader. The remaining assertion at `md/control_plane_test.lua:5` expects harness_only, absent from `md/control_plane.lua:11–18` in that kit. Decide the intended ingress contract and align both. These failures alone do not establish live runtime behavior.
5. **Major · False green onboarding.** `README.md:38–39` with only --with-local initialized zero kits and validation exited 0. For an offline core install use `sentinel sre init -p . --with-local "$SRE_INIT" --with-bundle core -n`. Assert the five names in `manifest.yaml:28–34`. Qualify the claims at `README.md:3,99,122`. The notice at `kits/sn.telemetry/fl/license_expiration_notice.lua:23–32,50` returns a stub with configured=false. State that no email is delivered.
6. **Major · Release evidence.** The audited revision has no tracked .github workflows. The subsequent manual runner check only prints runner information. Add public catalog checks and a licensed harness qualification job for each supported version. Run kits independently and retain load errors separately from test counts. Break a fixture deliberately to prove the check can fail.

## Viability & external ecosystem research

Release dates below are observed examples from upstream release feeds. Migration effort is an engineering estimate.

| Peer and activity | Strength, deployment and cost model | Decision for Sentinel |
|---|---|---|
| [Copier](https://github.com/copier-org/copier) · [9.19.1, Oct 13](https://github.com/copier-org/copier/releases) | Mature local MIT template tool. [Updates](https://copier.readthedocs.io/en/stable/updating/) account for template versions and project edits. No hosted service required. | Closest substitute for scaffolding. Pilot a local update comparison on one edited kit. Moderate effort to map versions and conflicts. Keep bundle resolution and validation in Sentinel. |
| [n8n](https://github.com/n8n-io/n8n) · [3.5.6, Dec 10](https://github.com/n8n-io/n8n/releases) | Broad visual integration catalog, self-hosted or cloud. Sustainable Use and enterprise licensing. External connectors can move data outside the host. | Adopt for connector-heavy workflows where Sentinel is optional. High migration cost for Lua, triggers and vault references. Test the existing converter with representative exports and report unsupported nodes. |
| [Windmill](https://github.com/windmill-labs/windmill) · [1.908.1, Dec 12](https://github.com/windmill-labs/windmill/releases) | Actively released scripts, flows and apps. Self-hosting keeps execution local. AGPL source build without enterprise features, commercial options and worker operating costs. | Prefer for greenfield multi-language automation. Switching existing kits requires rewriting runtime bindings and operating workers. Borrow its separation of reusable scripts and orchestration. |

None directly qualifies a Sentinel project. Use peer tools where they save integration work. Avoid adding a second mandatory runtime to local installs.

## Capability & quality gaps

- **P0 · Reliability and observability.** Report last successful sequence, retry count and failed event separately from last attempted run. Decide deletion semantics for the log-only paths at `reconcile.lua:119–121,146–148` before promising convergence.
- **P1 · Architecture.** The identical repository modules already share the same binding defect. Record a decision on generating both from one source versus enforcing parity with shared contract tests. Keep standalone installs viable.
- **P1 · Operator safety.** Preserve vault-only credentials and API-only state management as specified in `skills/sre-core/SKILL.md:23–34`. Demonstrate clear failure with an unconfigured disposable vault before testing external services. No live credentials or services were used.
- **P1 · Compatibility and UX.** The minimum in `manifest.yaml:2` remains unverified. Pin tested versions in the support table. In a fresh local core install, the generated AGENTS.md differed from the edited checkout and docs/ was absent. Test generated guidance separately and supply accessible manual links.
- **P2 · Upgrades.** Record installed provenance and show an overwrite preview for edited files. Require an edited local twin to survive a trial update.

### Diagnostic record

Used an isolated Git archive, temporary homes and fresh projects with Sentinel `checkpoint/security-baseline-2026-10-26-86-g180f7ba`. Reviewed recent history including 83aa31f and 733980e. GitHub returned zero issues across all states. No standalone PRD, decision log, build, formatter, lint target or dependency lockfile was present. The harness is external. No dependency or live deployment assurance follows from these checks.

| Check | Observed result |
|---|---|
| Local init with each bundle and all four together | Exit 0, template 1.0.0. SKM unavailable without login, local fallback warning. Combined install contained 13 kits. |
| sentinel sre validate -p . | Core and examples each passed 5 kits. Central bundle failed 4 checks, Edge 5. Combined failed 9. Adding all five manual kits produced the same 9 errors. Zero validator warnings. |
| sentinel sre test kits -p . | Exit 1 on Edge discovery before aggregate results. |
| sentinel sre test kits/NAME -p . separately | 15 non-WordPress kits passed 55 tests. Central 2 passed and 15 failed. Preview 57 passed and 6 failed. Edge failed to load. Total 114 passed, 21 failed, 0 reported skips across 17 completed suites. |
| Installed WordPress rerun | Same counts and Edge load error. No flakiness observed in that repeat. Other suites ran once. |
| Catalog inspection | 18 kit directories match 13 bundled and 5 manual entries. All 58 non-test Lua files have adjacent Markdown twins. Presence does not verify accuracy. |

## Low-hanging fruit (highest ROI first)

1. **Under an hour** — label WordPress unqualified, document the explicit offline bundle flag and show the expected kit count. Prevent empty installations passing as ready.
2. **Half a day** — run a per-kit loop with a combined failure exit and named results. Expose failures hidden behind the first load error.
3. **Half a day** — correct the shared database bindings and rerun the six failing Preview cases. Add a parity check for Edge.
4. **One day** — reconcile the Central contract and loader fixtures. Separate genuine media behavior failures from setup errors.

## Proposed upgrade themes (for roadmap planning)

- Establish a support matrix and reproducible clean-install checks. Reject an empty core fixture and a missing test.
- Qualify WordPress separately. Require recovery from interrupted replay and a real publish, preview, update and delete cycle before restoring support.
- Prove safe updates on customized projects before expanding the catalog. Compare a Copier trial with native bundle updates using identical local edits.
