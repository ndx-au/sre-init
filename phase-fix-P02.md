# Phase Fix Ledger — P02

- **Phase:** P02 — Restore WordPress package and test compatibility
- **Pass:** 1
- **Reviewed UTC:** 2026-12-13T15:32:06Z
- **Reviewed revision:** `55f0e02f857ef31231000690e27d5158a699381a` (`auto/review23`)
- **Verdict:** NEEDS_FIXES
- **Summary:** 1 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| P02-S01 | #8 | CLOSED | 55f0e02 | PASS | Both profiles and combined install validated, Central 17 |
| P02-S02 | #9 | CLOSED | 55f0e02 | PASS | Parity and database round trips, Preview 67 and Edge 68 |
| P02-S03 | #10 | OPEN | 55f0e02 | FAIL | [Missing minimum build](https://github.com/ndx-au/sre-init/issues/10#issuecomment-7675074754) |
| P02-S04 | #11 | OPEN | 55f0e02 | FAIL | [Requires #7 and #10](https://github.com/ndx-au/sre-init/issues/11#issuecomment-7675075104) |

## Open findings

- [ ] **F01** (Blocker) — **Slice:** P02-S03 (#10) · **Ref:** Minimum and current scheduler matrix
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 1 (55f0e02)
  - **Defect:** The licensed v0.3.0 build remains unavailable and P01 acceptance is pending.
  - **Reproduce:** Check upstream release and tag lists for the manifest minimum. Repeat the [installation and scheduler trial](https://github.com/ndx-au/sre-init/issues/10#issuecomment-7675074754).
  - **Expected vs observed:** Both supported builds required. Only v0.5.0 was available as a release. The development binary g180f7ba adds diagnostic coverage only.
  - **Required to close:** Resolve #6 and #7. Verify each profile and combined install, all suites and unmodified scheduled reconciliation against an empty disposable feed on both releases alongside separate disabled controls. Attach logs to #10 and repeat #11.

## Verified fixed (awaiting full phase clearance)

None.

## Exit gate & known-bad control log (Pass 1)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Package | 2, 1 and 13 kits, zero warnings | Removed reconcile_test.lua | Missing test rejected | PASS |
| Central | All 17 cases | Removed ingress field | true versus nil rejected | PASS |
| Repository | Both suites and parity | Scalar binding and one-sided drift | Table required and comparison failed | PASS |
| Scheduler | v0.5.0 accelerated empty feed 15:30:19–15:31:03 UTC, execution 09db7bc6-8360-451a-9457-8fefb7708ea4 SUCCESS | Disabled trigger | Zero triggers versus one in enabled copy | PASS |
| Release evidence | No complete matrix | Current and development build only | Minimum absent, gate remains open | FAIL |
