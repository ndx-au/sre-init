# Full-Auto Exit Report

- **Repository:** [ndx-au/sre-init](https://github.com/ndx-au/sre-init) (`main`)
- **Started UTC:** 2026-12-13T15:10:15Z · **Finished UTC:** 2026-12-13T16:05:49Z
- **Start revision:** `733980eb049cd70f734a89e8da0f0c0aff26405e` · **End revision:** `17e0985ea32f0a62bf30e9d03f838315a2855376` (before this report and final snapshot)
- **Overall outcome:** PARTIAL_WITH_BLOCKERS
- **Phases:** 1 clean · 5 partial · 0 blocked · 0 unplanned

## Phase outcome matrix

[Roadmap](ROADMAP.md) · [Reconciled evidence and GitHub issues](ROADMAP.state.json) · [Version policy](SUPPORT.md)

| Phase | Milestone | Status | Fix passes used | Slices closed / total | Retained fix ledger | Notes |
|---|---|---|---|---|---|---|
| P00 | M0 | PHASE_CLEAN | 0 | 3 / 3 | None | Both available builds passed documented offline installation and four negative controls. |
| P01 | M0 | PARTIAL | 2 | 2 / 4 | [P01](phase-fix-P01.md) | Hosted catalog check passed. Missing minimum blocks acceptance. |
| P02 | M1 | PARTIAL | 2 | 2 / 4 | [P02](phase-fix-P02.md) | Both available builds passed the WordPress suites. The minimum scheduler test is outstanding. |
| P03 | M1 | PARTIAL | 2 | 2 / 3 | [P03](phase-fix-P03.md) | Verified recovery, confirmed deletion handling and concurrent replay. Requires P02. |
| P04 | M1 | PARTIAL | 2 | 2 / 3 | [P04](phase-fix-P04.md) | Two live cycles passed. Requires P03. |
| P05 | M2 | PARTIAL | 2 | 1 / 3 | [P05](phase-fix-P05.md) | Controlled upgrade trials passed. Requires a released pair and P01. |

## Unresolvable blockers and deferred items

**B01 · External qualification** — P01 F01, P01-S03 [#6](https://github.com/ndx-au/sre-init/issues/6) and S04 [#7](https://github.com/ndx-au/sre-init/issues/7). The declared minimum Sentinel v0.3.0 was unavailable in installed tools and upstream tags and releases. The v0.3.1 tag and the development build cannot prove v0.3.0 support. Obtain an authorized, checksum-verified Linux binary for the exact minimum or explicitly revise the compatibility policy with new evidence. The release check correctly rejects a missing build.

**B02 · External qualification** — P05 F01, P05-S02 [#13](https://github.com/ndx-au/sre-init/issues/13). Only v0.4.0 is tagged in this template repository. Native and Copier trials used a controlled second revision, preserved custom edits and verified rollback. Repeat with the next genuine release tag. Keep manual staging in the meantime.

**B03 · Upstream dependencies** — P02 F01, P02-S03 [#10](https://github.com/ndx-au/sre-init/issues/10) and S04 [#11](https://github.com/ndx-au/sre-init/issues/11) require B01 and the minimum build scheduler run. P03 F02, P03-S03 [#17](https://github.com/ndx-au/sre-init/issues/17) depends on P02. P04 F02, P04-S03 [#20](https://github.com/ndx-au/sre-init/issues/20) depends on P03. P05 F02, P05-S03 [#14](https://github.com/ndx-au/sre-init/issues/14) requires P01. Re-run each independent review in dependency order.

All five retained phases reached the **two-pass fix cap**. Their open findings are listed above. Do not infer release readiness from individual passing suites. [All issues](https://github.com/ndx-au/sre-init/issues) carry the tested revisions, commands and evidence.

## Evidence and limitations

- On integrated revision `729bf46`, the [hosted catalog workflow](https://github.com/ndx-au/sre-init/actions/runs/49130697652) passed. Both v0.5.0 and development build g180f7ba passed 208 tests each across 18 installed kits. The final WordPress split was Central 17, Preview 67 and Edge 69. A manual workflow dispatch exercised the hosted runner. Pull request event delivery was not tested.
- The raw generated README linked to nine missing files. [Offline installation](README.md#quick-start) supplies the manual and manifest. The unmodified current-release quarter-hour scheduler ran once and its disabled control never fired in the [16:00 UTC trial](https://github.com/ndx-au/sre-init/issues/10#issuecomment-7675517025).
- A live WordPress origin exposed two defects missed by the original tests. A permanent deletion could stall replay of an earlier update, and overlapping workers could encounter SQLite locks. [Replay verification](https://github.com/ndx-au/sre-init/issues/17#issuecomment-7675400025) covers deletion, interruption, transient errors and concurrent transactions.
- The [live integration trial](https://github.com/ndx-au/sre-init/issues/19#issuecomment-7675498998) used disposable WordPress, MariaDB, a local callback relay, S3-compatible Moto storage, manual promotion and accelerated scheduled recovery. Repeated reloads can still register multiple jobs in the external harness. All 37 scheduled executions in that independent pair succeeded, and six redeliveries were skipped. Check every execution and monitor job counts. No shared harness changes were made.
- The independent reviewer caught broken navigation on bare kit routes and an evidence checker that accepted one successful worker despite failures in the same interval. [The repeat review](https://github.com/ndx-au/sre-init/issues/20#issuecomment-7675499337) verified the fixes. WordPress remains unqualified until the full chain clears.

The [final independent repeat](https://github.com/ndx-au/sre-init/issues/19#issuecomment-7675577964) advanced from sequence 62 to 70 in two cycles. All 45 scheduled executions succeeded and six duplicate deliveries were skipped. The disposable services and data were removed. The [final review](https://github.com/ndx-au/sre-init/issues/20#issuecomment-7675578311) retained only the P03 prerequisite.

## Retained fix files

The phase table links the five retained ledgers. P00 needed no ledger. Preserve each until all its findings and live issues clear.

## Recommended resume order

1. Resolve B01. Run the [licensed matrix](SUPPORT.md#licensed-runs) against both exact builds, retain the missing-version control and review P01.
2. Confirm WordPress package, database and scheduler behavior on both builds, then rerun P02 and P03 independent checks. Repeat the [live trial](docs/wordpress-trial.md) and review P04. Keep the failure cases for lost delivery, failed sibling executions and retained content.
3. Once a second template release exists and P01 clears, run both upgrade procedures on the released pair with local edits, inspect the preview and verify rollback before closing P05.
4. Reconcile the state from live issues after each transition. Preserve the current support labels until each release gate passes.
