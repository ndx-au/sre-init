# Phase Fix Ledger — P03

- **Phase:** P03 — Protect replay progress across failures
- **Pass:** 1
- **Reviewed UTC:** 2026-12-13T15:31:20Z
- **Reviewed revision:** `55f0e02f857ef31231000690e27d5158a699381a` (`auto/review23`)
- **Verdict:** NEEDS_FIXES
- **Summary:** 2 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| P03-S01 | #15 | OPEN | 55f0e02 | FAIL | [Reopened after the live deletion case](https://github.com/ndx-au/sre-init/issues/15#issuecomment-7675059777) |
| P03-S02 | #16 | OPEN | 55f0e02 | FAIL | [Missing restart case](https://github.com/ndx-au/sre-init/issues/16#issuecomment-7675060551) |
| P03-S03 | #17 | OPEN | 55f0e02 | FAIL | Pending both findings |

## Open findings

- [ ] **F01** (Major) — **Slice:** P03-S01 (#15) and P03-S02 (#16) · **Ref:** kits/sn.wp-edge/md/events.lua:5–29
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 1 (55f0e02)
  - **Defect:** An update to an already hard-deleted post blocks its own tombstone during replay.
  - **Reproduce:** Follow #19 on WordPress with media and post 5 through sequence 2. Interrupt delivery, update post 5 at 3, permanently delete at 4 and reconcile.
  - **Expected vs observed:** Expected deleted content at cursor 4. Live execution f97ad4b4-61e6-4f9e-8c96-b00267608716 stopped at cursor 2 with an entity fetch failure at 3.
  - **Required to close:** Recognize a confirmed later deletion for the same entity, preserve unrelated events, add API recovery coverage including a transient 404 without deletion that must still fail, repeat original controls and live trial.
- [ ] **F02** (Blocker) — **Slice:** P03-S03 (#17) · **Ref:** P02 gate
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 1 (55f0e02)
  - **Defect:** P02 lacks minimum-build evidence.
  - **Reproduce:** Inspect #11 and the P02 ledger.
  - **Expected vs observed:** Required P02 acceptance remains open.
  - **Required to close:** Qualify both supported builds and independently close #11 before P03 acceptance.

## Verified fixed (awaiting full phase clearance)

None.

## Exit gate & known-bad control log (Pass 1)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Ordered replay | Entity, page and interrupted acknowledgement recovered from 1 to 3 through three v0.5.0 restarts | Advance past failure | Incorrect cursor rejected | PASS |
| Status | Failed fetch visible in health | Report success | Unexpected SUCCESS rejected | PASS |
| Effective writes | One write per ID and correct content | Repeat media change | Extra write rejected | PASS |
| Deletes | Isolated post and media deletes succeeded, unknown 6 blocked | Update and delete while offline | Expected convergence, blocked before tombstone | FAIL |

Run `python3 scripts/check-wp-replay.py --sentinel /path/to/sndev --controls`. The first run hit an HTTP timeout during severe host I/O pressure. An unchanged rerun passed all original cases and controls. The additional real-origin case came from the parallel P04 trial in #19.
