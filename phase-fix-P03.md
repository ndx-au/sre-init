# Phase Fix Ledger — P03

- **Phase:** P03 — Protect replay progress across failures
- **Pass:** 2
- **Reviewed UTC:** 2026-12-13T15:39:15Z
- **Reviewed revision:** `87abb954ab1c0419aa90f3eb8669271ef11c61ea` (`main`)
- **Verdict:** NEEDS_FIXES
- **Summary:** 2 open · 1 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| P03-S01 | #15 | OPEN | 8833bac | FAIL | [Live recovery](https://github.com/ndx-au/sre-init/issues/15#issuecomment-7675130941) confirmed via GET /ex. |
| P03-S02 | #16 | CLOSED | 87abb95 | PASS | [Restart and deletion cases](https://github.com/ndx-au/sre-init/issues/16#issuecomment-7675131805) reproduced. |
| P03-S03 | #17 | OPEN | 87abb95 | FAIL | Pending P02 acceptance |

## Open findings

- [ ] **F02** (Blocker) — **Slice:** P03-S03 (#17) · **Ref:** P02 gate
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 2 (87abb95)
  - **Defect:** P02 lacks minimum-build evidence.
  - **Reproduce:** Inspect #11 and the P02 ledger.
  - **Expected vs observed:** Required P02 acceptance remains open.
  - **Required to close:** Qualify both supported builds and independently close #11 before P03 acceptance.

- [ ] **F03** (Major) — P03-S01 (#15) · `kits/sn.wp-edge/md/events.lua:115–120`
  - **First and last seen** P04 cross-phase review at 8833bac after P03 pass 2, 2026-12-13T15:45Z.
  - **Defect** Concurrent scheduled delivery during deletion can fail one execution with SQLite lock error 517 despite another reaching the final cursor.
  - **Reproduce** Start fresh Edge on v0.5.0, issue two reloads, interrupt after sequence 16, update and hard-delete the same post at 17–18 and await scheduled replay.
  - **Expected vs observed** All contenders should converge. [Live execution evidence](https://github.com/ndx-au/sre-init/issues/15#issuecomment-7675288952) shows one processed both, one skipped both and a third failed.
  - **Required to close** Verify every overlapping result, health, contiguous progress and a single effective change per event. Prove unrelated failures still stop replay.

## Verified fixed (awaiting full phase clearance)

- [x] **F01** (Major) — **Slice:** P03-S01 (#15) and P03-S02 (#16) · **Ref:** kits/sn.wp-edge/md/events.lua:5–29
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 2 (87abb95)
  - **Defect:** An update to an already hard-deleted post blocks its own tombstone during replay.
  - **Reproduce:** Follow #19 on WordPress with media and post 5 through sequence 2. Interrupt delivery, update post 5 at 3, permanently delete at 4 and reconcile.
  - **Expected vs observed:** Expected deleted content at cursor 4. Live execution f97ad4b4-61e6-4f9e-8c96-b00267608716 stopped at cursor 2 with an entity fetch failure at 3.
  - **Verified fixed:** Pass 2 at 87abb95. [Replay evidence](https://github.com/ndx-au/sre-init/issues/17#issuecomment-7675173040) confirms ordinary 404s stop and matching hard deletions permit recovery. Unrelated changes survived replay.

## Exit gate & known-bad control log (Pass 1)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Ordered replay | Entity, page and interrupted acknowledgement recovered from 1 to 3 through three v0.5.0 restarts | Advance past failure | Incorrect cursor rejected | PASS |
| Status | Failed fetch visible in health | Report success | Unexpected SUCCESS rejected | PASS |
| Effective writes | One write per ID and correct content | Repeat media change | Extra write rejected | PASS |
| Deletes | Isolated post and media deletes succeeded, unknown 6 blocked | Update and delete while offline | Expected convergence, blocked before tombstone | FAIL |

Run `python3 scripts/check-wp-replay.py --sentinel /path/to/sndev --controls`. The first run hit an HTTP timeout during severe host I/O pressure. An unchanged rerun passed all original cases and controls. The additional real-origin case came from the parallel P04 trial in #19.

## Exit gate & known-bad control log (Pass 2)

[Independent reproduction](https://github.com/ndx-au/sre-init/issues/17#issuecomment-7675173040) at `87abb95`. F01 verified fixed. Four restart trials passed and all five controls failed as intended. Direct API reads confirmed live recovery from cursor 2 to 4 with one deletion and zero retries. F02 remains open on the P02 gate.

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
|---|---|---|---|---|
| Ordered restart | Entity, page and interrupted acknowledgement recovered to 3 from 1 | Advance past failed sequence | Incorrect cursor rejected | PASS |
| Error signal | Failure reported with retry count 1 | Return success on failed fetch | Unexpected success rejected | PASS |
| Mutation count | One write per event after restart | Duplicate write | Extra mutation rejected | PASS |
| Missing entity | No proof, mismatched identity, gap, trash and HTTP 503 halted replay | Acknowledge every 404 | False success rejected | PASS |
| Confirmed hard deletion | Cross-page deletion reached 4, unrelated update preserved through 7, live GET /ex confirmed cursor 4 | Ignore confirmed deletion | Stalled recovery rejected | PASS |
| Entry | P02 requires both licensed versions | Omit minimum release | Qualification correctly withheld | FAIL |
