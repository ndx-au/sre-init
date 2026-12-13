# Phase Fix Ledger — P04

- **Phase** P04 — Qualify the full WordPress workflow
- **Pass** 3
- **Reviewed UTC** 2026-12-13T16:05:06Z
- **Reviewed revision** `62385bf9531d04c6d0befb5401a51a22687cf37c` (`auto/review04c`)
- **Verdict** NEEDS_FIXES
- **Summary** 1 open · 3 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| P04-S01 | #18 | CLOSED | 62385bf | PASS | [Navigation and controls](https://github.com/ndx-au/sre-init/issues/18#issuecomment-7675563832) |
| P04-S02 | #19 | CLOSED | 62385bf | PASS | [Two consecutive live trials](https://github.com/ndx-au/sre-init/issues/19#issuecomment-7675577964) |
| P04-S03 | #20 | OPEN | 62385bf | FAIL | [Review](https://github.com/ndx-au/sre-init/issues/20#issuecomment-7675578311) awaits P03 acceptance. |

## Open findings

- [ ] **F02** (Blocker) — P04-S03 (#20) · P03 exit
  - **First seen** Pass 1 (8833bac) · **Last checked** Pass 3 (62385bf)
  - **Defect** P03 acceptance remains open.
  - **Reproduce** Check [#17](https://github.com/ndx-au/sre-init/issues/17) and [P03 F02](phase-fix-P03.md).
  - **Expected vs observed** P04 requires an accepted P03. P03 fixed the concurrent delivery failure but the prerequisite P02 matrix still lacks Sentinel v0.3.0.
  - **Required to close** Qualify the minimum build and independently clear P01, P02 and P03 before accepting P04. Leave support unqualified.

## Verified fixed (awaiting full phase clearance)

- [x] **F01** — P04-S01 (#18), pass 3 at 62385bf. Both kits and promoted templates retained correct navigation on bare roots, trailing slashes and named page URLs.
- [x] **F03** — P04-S01 (#18), pass 3 at 62385bf. Every worker in the two live windows matched a successful terminal result at the final cursor. Missing and failed siblings failed the checker.
- [x] **F04** — P04-S02 (#19), pass 3 at 62385bf. Real publication, visible promotion, interrupted delivery, recovery, restored delivery and duplicate suppression succeeded twice.

## Exit gate & known-bad control log (Pass 3)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Kit validation | Clean archive on v0.5.0 and g180f7ba, 208 tests each, parity and catalog clean. | Zero-ID and failed inserts | PHP test suppressed both deliveries. | PASS |
| Vault | Both active services passed. | Fresh harness without passphrase | Initialization refusal, no write marker. | PASS |
| Navigation | 21 links before and 26 after promotion passed. | Remove kit prefixes | Four wrong JSON responses detected. | PASS |
| Evidence | Accepted both live cycles and all 45 scheduled results. | Failed and missing sibling, 13 fixture mutations | All rejected as intended. | PASS |
| Recovery | Accelerated 16:03 and 16:04 UTC on v0.5.0. Cursor 62 to 66 to 70. All 22 and 23 workers succeeded with two processed events per recovery. | Withhold recovery at 68 against 70 | Incomplete trial and missing acknowledgement each blocked acceptance. | PASS |
| Delivery and visibility | Six restored callbacks skipped. Each post deletion matched the origin. | Temporarily retain the deleted title | Stale state rejected. Original template restored. | PASS |
| Predecessor | Require #17 closed. | Check live open issue against gate | P03 blocks acceptance after two fix passes. | FAIL |

## Exit gate & known-bad control log (Pass 2)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Kit validation | Clean archive on v0.5.0 and g180f7ba, each 55 baseline and 153 WordPress cases. Catalog, PHP delivery and parity passed. | Failed and zero-ID inserts | Both suppressed delivery. | PASS |
| Vault | Both active harnesses passed. | Fresh v0.5.0 Edge without passphrase | Checker required initialization, chained write marker absent. | PASS |
| Navigation | Both kits before promotion and 26 links after promotion resolved correctly. | Remove kit prefixes from promoted copy. | Bare stylesheet and HTML destinations returned JSON errors, detected. | PASS |
| Evidence | Two-run fixture and redacted live pair accepted. | Thirteen fixture mutations, example source, missing and failed worker on live pair. | Each rejected for intended reason. | PASS |
| Scheduled recovery | Accelerated v0.5.0 runs at 15:58 and 15:59 UTC, 54 to 58 to 62. All 18 and 19 workers respectively succeeded. | Withhold recovery after deletion at 62 with cursor 60. | Missing recovery failed. No double processing across workers. | PASS |
| Delivery and visibility | Each live cycle delivered two callbacks, promoted a visible marker and skipped three restored duplicate callbacks. | Serve a retained title after deletion. | Stale rendering rejected and correct template restored. | PASS |
| Predecessor | [#17](https://github.com/ndx-au/sre-init/issues/17) must be complete. | Check open prerequisites. | Open P03 blocks acceptance. | FAIL |

## Exit gate & known-bad control log (Pass 1)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Kit validation | Clean archive, v0.5.0 and g180f7ba each passed 55 baseline + 152 WordPress cases. PHP lint, delivery test and parity passed. | Zero-ID and failed inserts | Both suppressed delivery. | PASS |
| Vault | Active disposable instances passed preflight. | Fresh v0.5.0 Edge without passphrase | Required initialization message and no chained write. Both observed. | PASS |
| Evidence | Two-run fixture accepted. | Eight fixture mutations plus an example file passed as observed evidence | All rejected with the expected reasons. | PASS |
| Navigation | Both explicit listings linked to HTML with the seeded marker and text/css. Post and page views rendered correctly. | Bare entry without trailing slash | Checks detected invalid JSON responses in place of CSS and HTML. | FAIL |
| Scheduled recovery | Four successes at 15:48 UTC, cursor 26 to 30. | After another reload and gap, count all executions at 15:49. | Final cursor reached 34 but four of seven executions failed. Two consecutive clean cycles required. | FAIL |
| Stale content | Restoring the template rendered absence. | Suppressed recovery and retained title after deletion | The checker rejected missing recovery and stale rendering separately. | PASS |
