# Sentinel sre-init roadmap

Plan revision 1 · 2026-12-14 · Based on the [overhaul audit](docs/overhaul-audit.md) at `733980e`.

**Delivery** — See the issue mappings in each phase and [live issue snapshot](ROADMAP.state.json). The [README](README.md) defines product intent in the absence of a separate PRD. The [manifest](manifest.yaml) defines bundle membership. Fix numbers below refer to the [prioritized findings](docs/overhaul-audit.md#required-fixes-prioritized).

## Milestones

| Milestone | Operator outcome | Release decision and external qualification |
|---|---|---|
| M0 — Trustworthy starter installs | Operators know which profiles work and can reproduce a local install. | P00 and P01 must pass. Qualify core and examples on licensed Sentinel builds for the declared minimum and current supported release. List manual kits separately. |
| M1 — Recoverable WordPress replication | Operators can publish, preview and recover missed changes without losing updates. | After M0, require P02–P04 and a live disposable WordPress central, preview and edge trial. Keep both WordPress profiles unqualified until then. |
| M2 — Safe template upgrades | Operators can review changes and retain local work. | After M0, require P05 on a customized project from a prior release. Limit claims to profiles that passed their own qualification. |

M0 can ship independently. Prioritize M1 after M0. P05 may proceed if an external WordPress trial is blocked. Exclude new profiles, a general connector platform, harness implementation changes and mandatory third-party tooling. Record any required harness change as an external dependency.

## Verification and ownership

Use the [agent workflow](AGENTS.md) and [workslice template](.github/ISSUE_TEMPLATE/workslice.md). At each phase entry search open and closed issues, map each deliverable and gate to a Pnn-Snn issue with dependencies, and reserve independent review. Create ROADMAP.state.json with the first live mappings. Full-auto opened all six phases for independent work. Entry conditions still govern integrated acceptance. Each review slice depends on its predecessor gate where applicable.

For every gate, run the good case and each known-bad control through the same check in separate disposable copies. A control must fail for the intended reason. Record the revision, harness version, fixture, commands, expected and observed outcomes and sanitized logs on the owning issue. An independent reviewer repeats the decisive checks at the final revision. Missing evidence, skipped required cases and unavailable external environments keep the affected gate open.

## Phases

### P00 — Make local installation verifiable

**M0 · Entry** — No predecessor. Obtain a local template checkout, clean directories and a licensed harness. Covers [Quick start](README.md#quick-start), [Bundles](README.md#bundles) and fixes 5–6.

Document the explicit offline bundle flag, empty scaffold behavior, telemetry stub and WordPress limitations. Check generated guidance separately from source documentation.

- **Exit** — Follow the documented commands from empty directories. The bare scaffold contains zero kits. Core and examples each contain exactly their five declared kits and pass `sentinel sre validate -p .` with zero errors and warnings. Confirm installed skill paths and manual links resolve. Reconcile all 18 kit directories against 13 bundled and five manual entries with no omissions or duplicates.
- **Known-bad controls** — Omit the core selector, swap one kit for another without changing the count, break a generated reference and duplicate a manifest entry. Each corresponding check must reject its fixture even if validation exits zero.

| Slice | Outcome | Requires |
|---|---|---|
| [P00-S01](https://github.com/ndx-au/sre-init/issues/1) | Document offline installs and check generated guidance | None |
| [P00-S02](https://github.com/ndx-au/sre-init/issues/2) | Check exact kit membership and clean local validation | None |
| [P00-S03](https://github.com/ndx-au/sre-init/issues/3) | Independently verify P00 exit gates | P00-S01, P00-S02 |

### P01 — Make support claims reproducible in CI

**M0 · Entry** — P00 passed. Identify the minimum declared in the manifest and a current supported harness build. Covers [Contributing](README.md#contributing), fix 6 and the audit compatibility gap.

Run public catalog, YAML and Lua twin checks on pull requests. Run licensed installation and per-kit checks in an authorized environment. Keep runtime credentials in the vault. Publish a versioned results table with a separate WordPress qualification status.

- **Exit** — On both builds, install each bundle independently and all four together, then add manual kits. Report every kit by name, including load failures. Require all 15 non-WordPress suites to load and pass with zero skips, at least the audited 55 passing cases and no validation errors for that set. Retain a failing WordPress result separately until M1 passes. A missing build leaves its compatibility claim unverified.
- **Known-bad controls** — Remove a Lua twin, introduce a failing assertion, stop one kit during loading and omit one version run. Verify the relevant checks fail, later suites still run and the incomplete matrix cannot qualify a release.

| Slice | Outcome | Requires |
|---|---|---|
| [P01-S01](https://github.com/ndx-au/sre-init/issues/4) | Enforce public catalog checks on pull requests | None |
| [P01-S02](https://github.com/ndx-au/sre-init/issues/5) | Run all installed kits and report version coverage | None |
| [P01-S03](https://github.com/ndx-au/sre-init/issues/6) | Qualify the minimum and current licensed builds | P01-S02 |
| [P01-S04](https://github.com/ndx-au/sre-init/issues/7) | Independently verify P01 exit gates | P01-S01, P01-S02, P01-S03, P00-S03 |

### P02 — Restore WordPress package and test compatibility

**M1 · Entry** — P01 passed with reproducible WordPress diagnostics. Covers [WordPress profiles](docs/wordpress.md) and fixes 2–4.

Add both compatibility matrices and seven missing flow tests. Correct parameter binding in both repository modules. Record the shared-module maintenance decision, reconcile the Central ingress contract and resolve module and trigger discovery without disabling the schedule.

- **Exit** — Both WordPress installs and the combined 13-kit install validate cleanly on the M0 matrix. All three WordPress suites load with zero failures or skips. Exercise all 17 Central and 63 Preview baseline cases plus the new flow cases. Verify database round trips, identical repository behavior and actual scheduled reconciliation.
- **Known-bad controls** — Remove a required flow test, restore a scalar database binding, omit the agreed ingress field and disable the schedule. Require distinct failures in validation, database, contract and scheduled-run checks.

| Slice | Outcome | Requires |
|---|---|---|
| [P02-S01](https://github.com/ndx-au/sre-init/issues/8) | Restore WordPress package discovery and Central contracts | None |
| [P02-S02](https://github.com/ndx-au/sre-init/issues/9) | Align Preview and Edge database contracts | None |
| [P02-S03](https://github.com/ndx-au/sre-init/issues/10) | Qualify WordPress installations and scheduled replay on both builds | P02-S01, P02-S02 |
| [P02-S04](https://github.com/ndx-au/sre-init/issues/11) | Independently verify P02 exit gates | P02-S01, P02-S02, P02-S03, P01-S04 |

### P03 — Protect replay progress across failures

**M1 · Entry** — P02 passed. Prepare an ordered event feed and a disposable store. Covers fix 1 and the audit reliability gap.

Define deletion and unknown-event handling. Advance acknowledgement only through contiguous successful work. Report attempted run, successful sequence, retries and failed sequence separately.

- **Exit** — Deliver events 1–3, fail the fetch for 2 and observe a failed run with cursor 1. Restart, recover and redeliver the page. Require cursor 3, correct final content and one effective change per event. Repeat with a page fetch failure and interruption between write and acknowledgement. Verify outcomes through supported APIs.
- **Known-bad controls** — Advance past 2, report a failed page as successful, and replay a write without deduplication in separate fixtures. The same checks must detect lost work, false success and duplicate effects.

| Slice | Outcome | Requires |
|---|---|---|
| [P03-S01](https://github.com/ndx-au/sre-init/issues/15) | Make replay acknowledgement contiguous and observable | None |
| [P03-S02](https://github.com/ndx-au/sre-init/issues/16) | Verify restart recovery through supported APIs | P03-S01 |
| [P03-S03](https://github.com/ndx-au/sre-init/issues/17) | Independently verify P03 exit gates | P03-S01, P03-S02, P02-S04 |

### P04 — Qualify the full WordPress workflow

**M1 · Entry** — P03 passed. Arrange a disposable WordPress origin with the supported plugin, licensed harness instances and test storage. Covers [WordPress operations](docs/wordpress.md) and fixes 1–4.

- **Exit** — Verify an unconfigured vault gives an actionable failure before external writes. Configure through the API. Publish content and media, preview a change, promote it, interrupt delivery, update and delete content, then recover through scheduled replay. Compare visible content, media and deletion state with the origin after each stage. Require two consecutive clean runs, zero missing or duplicate changes and no unresolved M1 defects. Attach evidence before changing support labels.
- **Known-bad controls** — Leave the vault unavailable for the positive trial, suppress recovery after a confirmed delivery gap and retain a deleted item. Each must prevent qualification.

| Slice | Outcome | Requires |
|---|---|---|
| [P04-S01](https://github.com/ndx-au/sre-init/issues/18) | Prepare a repeatable WordPress trial and acceptance checks | None |
| [P04-S02](https://github.com/ndx-au/sre-init/issues/19) | Run two live central, preview and edge trials | P04-S01 |
| [P04-S03](https://github.com/ndx-au/sre-init/issues/20) | Independently verify P04 exit gates | P04-S01, P04-S02, P03-S03 |

### P05 — Evaluate upgrades on customized projects

**M2 · Entry** — P01 passed. Obtain two tagged template versions and a disposable project with an edited Lua file, its twin and unrelated local work. Covers [Project versioning](README.md#project-versioning) and the [Copier comparison](docs/overhaul-audit.md#viability--external-ecosystem-research).

Compare a native update procedure with a local Copier trial on the same inputs. Record provenance, conflicts, dependencies and operator steps in a decision record. Document the chosen procedure or retain manual updates if neither qualifies.

- **Exit** — Preview all changed paths before writing. Preserve unrelated work byte for byte, require explicit resolution of overlapping edits, validate and run affected suites after upgrade, then demonstrate rollback to the starting file hashes. A second application of the same resolved update produces no diff.
- **Known-bad controls** — Hide an overwrite from the preview, silently replace a customized twin and omit a file from rollback. Require the preview, preservation and rollback checks to catch each defect. Withhold upgrade support if any control escapes.

| Slice | Outcome | Requires |
|---|---|---|
| [P05-S01](https://github.com/ndx-au/sre-init/issues/12) | Compare a native update and Copier on identical project edits | None |
| [P05-S02](https://github.com/ndx-au/sre-init/issues/13) | Qualify upgrades against two released template tags | P05-S01 |
| [P05-S03](https://github.com/ndx-au/sre-init/issues/14) | Independently verify P05 exit gates | P05-S01, P05-S02, P01-S04 |
