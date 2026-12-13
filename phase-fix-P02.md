# Phase Fix Ledger — P02

- **Phase:** P02 — Restore WordPress package and test compatibility
- **Pass:** 3
- **Reviewed UTC:** 2026-12-13T16:02:28Z
- **Reviewed revision:** `e124caee16482068342d904b19b67299795f6da5` (`auto/review02c`)
- **Verdict:** NEEDS_FIXES
- **Summary:** 1 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| P02-S01 | #8 | CLOSED | e124cae | PASS | Both profiles and combined install validated, Central 17 |
| P02-S02 | #9 | CLOSED | e124cae | PASS | Parity and database round trips, Preview 67 and Edge 69 |
| P02-S03 | #10 | OPEN | e124cae | FAIL | [Missing minimum build](https://github.com/ndx-au/sre-init/issues/10#issuecomment-7675542790) |
| P02-S04 | #11 | OPEN | e124cae | FAIL | [Requires #7 and #10](https://github.com/ndx-au/sre-init/issues/11#issuecomment-7675543133) |

## Open findings

- [ ] **F01** (Blocker) — **Slice:** P02-S03 (#10) · **Ref:** Minimum and current scheduler matrix
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 3 (e124cae)
  - **Defect:** The licensed v0.3.0 build remains unavailable and P01 acceptance is pending.
  - **Reproduce:** Check upstream release and tag lists for the manifest minimum. Repeat the [installation and scheduler trial](https://github.com/ndx-au/sre-init/issues/10#issuecomment-7675542790).
  - **Expected vs observed:** Both supported builds required. Only v0.5.0 was available as a release. The development binary g180f7ba adds diagnostic coverage only.
  - **Required to close:** Resolve #6 and #7. Verify each profile and combined install, all suites and unmodified scheduled reconciliation against an empty disposable feed on both releases alongside separate disabled controls. Attach logs to #10 and repeat #11.

## Verified fixed (awaiting full phase clearance)

None.

## Exit gate & known-bad control log (Pass 3)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Package | 2, 1 and 13 kits, zero warnings | Removed reconcile_test.lua | Missing test rejected | PASS |
| Central | All 17 cases | Removed ingress field | true versus nil rejected | PASS |
| Repository | Both suites and parity | Scalar binding and one-sided drift | Table required and comparison failed | PASS |
| Scheduler | v0.5.0 accelerated empty feed 16:01:34–16:02:15 UTC, execution 71946081-4f21-4bd0-9365-a1610b41b227 SUCCESS | Disabled trigger | Zero triggers versus one in enabled copy | PASS |
| Release evidence | No complete matrix | Current and development build only | Release check exited 2 after 208 passes per binary | FAIL |

The [normal quarter-hour execution](https://github.com/ndx-au/sre-init/issues/10#issuecomment-7675517025) succeeded on v0.5.0 at 16:00 UTC. Two fix attempts are exhausted. F01 still needs the licensed minimum.
