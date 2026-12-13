# Phase Fix Ledger — P03

- **Phase:** P03 — Protect replay progress across failures
- **Pass:** 3
- **Reviewed UTC:** 2026-12-13T15:53:11Z
- **Reviewed revision:** `7643d3cbce3cde2ed1867cb58d293b5008991de4` (`main`)
- **Verdict:** NEEDS_FIXES
- **Summary:** 1 open · 2 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| P03-S01 | #15 | CLOSED | 7643d3c | PASS | [Live recovery](https://github.com/ndx-au/sre-init/issues/15#issuecomment-7675130941) confirmed via GET /ex. |
| P03-S02 | #16 | CLOSED | 7643d3c | PASS | [Restart and deletion cases](https://github.com/ndx-au/sre-init/issues/16#issuecomment-7675131805) reproduced. |
| P03-S03 | #17 | OPEN | 7643d3c | FAIL | Pending P02 acceptance |

## Open findings

- [ ] **F02** (Blocker) — **Slice:** P03-S03 (#17) · **Ref:** P02 gate
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 3 (7643d3c)
  - **Defect:** P02 lacks minimum-build evidence.
  - **Reproduce:** Inspect #11 and the P02 ledger.
  - **Expected vs observed:** Required P02 acceptance remains open.
  - **Required to close:** Qualify both supported builds and independently close #11 before P03 acceptance.

## Verified fixed (awaiting full phase clearance)

- [x] **F01** (Major) — **Slice:** P03-S01 (#15) and P03-S02 (#16) · **Ref:** kits/sn.wp-edge/md/events.lua:5–29
  - **First seen:** Pass 1 (55f0e02) · **Last checked:** Pass 3 (7643d3c)
  - **Defect:** An update to an already hard-deleted post blocks its own tombstone during replay.
  - **Reproduce:** Follow #19 on WordPress with media and post 5 through sequence 2. Interrupt delivery, update post 5 at 3, permanently delete at 4 and reconcile.
  - **Expected vs observed:** Expected deleted content at cursor 4. Live execution f97ad4b4-61e6-4f9e-8c96-b00267608716 stopped at cursor 2 with an entity fetch failure at 3.
  - **Verified fixed:** Pass 2 at 87abb95. [Replay evidence](https://github.com/ndx-au/sre-init/issues/17#issuecomment-7675173040) confirms ordinary 404s stop and matching hard deletions permit recovery. Unrelated changes survived replay.

- [x] **F03** (Major) — P03-S01 (#15) · `kits/sn.wp-edge/md/events.lua:115–120`
  - **First seen** P04 cross-phase review at 8833bac after P03 pass 2, 2026-12-13T15:45Z.
  - **Defect** Concurrent scheduled delivery during deletion can fail one execution with SQLite lock error 517 despite another reaching the final cursor.
  - **Reproduce** Start fresh Edge on v0.5.0, issue two reloads, interrupt after sequence 16, update and hard-delete the same post at 17–18 and await scheduled replay.
  - **Expected vs observed** All contenders should converge. [Live execution evidence](https://github.com/ndx-au/sre-init/issues/15#issuecomment-7675288952) shows one processed both, one skipped both and a third failed.
  - **Verified fixed** Pass 3 at 7643d3c. All three HTTP workers succeeded on each available build. Removing the SQLite writer reservation reproduced lock failures. [Evidence](https://github.com/ndx-au/sre-init/issues/17#issuecomment-7675400025).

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

## Exit gate & known-bad control log (Pass 3)

[Independent pass 3](https://github.com/ndx-au/sre-init/issues/17#issuecomment-7675400025) ran the replay fixture and controls on v0.5.0 and g180f7ba. Each build also passed 207 tests. Two fix passes are exhausted. Keep the gate open for F02.

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
|---|---|---|---|---|
| Contention | Three simultaneous runs reached 4, two events processed in total and one effective deletion | Remove writer reservation and synchronize receipt reads | SQLite lock detected on both builds | PASS |
| Restart | Three faults recovered from 1 to 3 with one write per event | Skip failed event, claim false success or write twice | Wrong cursor, status and mutation count rejected separately | PASS |
| Deletion | Cross-page recovery to 4 and preservation of unrelated work through 7 | Blindly accept missing entities or ignore confirmed deletion | Both premature success and stalled progress rejected | PASS |
| Entry | P02 needs both supported versions | Missing minimum build | P02 remains open as required | FAIL |

The controlled HTTP trial uses a simulated feed. An exploratory seven-request barrier hit a request limit or timed out. Verify all real scheduled executions separately under [P04](https://github.com/ndx-au/sre-init/issues/19).
