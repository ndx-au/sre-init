# Phase Fix Ledger — P05

- **Phase:** P05 — Evaluate upgrades on customized projects
- **Pass:** 3
- **Reviewed UTC:** 2026-12-13T15:39:15Z
- **Reviewed revision:** `87abb954ab1c0419aa90f3eb8669271ef11c61ea` (`main`)
- **Verdict:** NEEDS_FIXES
- **Summary:** 2 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
|---|---|---|---|---|---|
| P05-S01 | #12 | CLOSED | 87abb95 | PASS | Native and Copier produced identical contents in both scenarios. |
| P05-S02 | #13 | OPEN | 87abb95 | FAIL | Missing second released tag. |
| P05-S03 | #14 | OPEN | 87abb95 | FAIL | [Independent evidence](https://github.com/ndx-au/sre-init/issues/14#issuecomment-7675172711) awaits both qualifications. |

## Open findings

- [ ] **F01** (Blocker) — **Slice:** P05-S02 (#13) · **Ref:** Release pair
  - **First seen:** Pass 1 (c87f618) · **Last checked:** Pass 3 (87abb95)
  - **Defect:** Only one template tag is published.
  - **Reproduce:** Run `git ls-remote --tags origin`.
  - **Expected vs observed:** Two release inputs required. Only v0.4.0 and its peeled commit appeared.
  - **Required to close:** Repeat the [trial](docs/decisions/kit-upgrades.md) on two released tags with changed core agent contents. Record all controls and hashes on [#13](https://github.com/ndx-au/sre-init/issues/13).
- [ ] **F02** (Blocker) — **Slice:** P05-S03 (#14) · **Ref:** P01 prerequisite
  - **First seen:** Pass 1 (c87f618) · **Last checked:** Pass 3 (87abb95)
  - **Defect:** P01 qualification remains open.
  - **Reproduce:** Inspect [#7](https://github.com/ndx-au/sre-init/issues/7) and its prerequisite #6.
  - **Expected vs observed:** Closed with full support matrix required. Both open pending the minimum binary.
  - **Required to close:** Verify P01 and repeat P05 review on the qualified versions.

## Verified fixed (awaiting full phase clearance)

None through pass 3.

## Exit gate & known-bad control log (Pass 1)

Ran `scripts/upgrade-trial.py v0.4.0 733980e --sentinel /path/to/sndev` using Copier 9.19.1 and Sentinel v0.5.0. Both methods validated with zero warnings and passed 11 tests without skips in each scenario. Each control ran four times.

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
|---|---|---|---|---|
| Preview | Seven real changes and nine with two conflicts | Omit overwrite | Rejected incomplete preview as required | PASS |
| Preservation | Explicit resolution, unrelated bytes intact and repeat produced no diff | Replace customized twin | Rejected lost twin as required | PASS |
| Rollback | Every restored digest matched original fb3b8d48… | Omit restoration | Rejected incomplete rollback as required | PASS |
| Release support | Controlled trial only | Untagged second input | Correctly withheld support | FAIL |

## Exit gate & known-bad control log (Pass 2)

[Independent reproduction](https://github.com/ndx-au/sre-init/issues/14#issuecomment-7675056510) at `d2087af`. Native and Copier trials passed all four cases with twelve rejected controls. P05 F01 and F02 remain open because only one release tag exists and P01 lacks the minimum binary.

Ran `scripts/upgrade-trial.py v0.4.0 733980e --sentinel /path/to/sndev` using Copier 9.19.1 and Sentinel v0.5.0. Both methods validated with zero warnings and passed 11 tests without skips in each scenario. Each control ran four times.

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
|---|---|---|---|---|
| Preview | Seven real changes and nine with two conflicts | Omit overwrite | Rejected incomplete preview as required | PASS |
| Preservation | Explicit resolution, unrelated bytes intact and repeat produced no diff | Replace customized twin | Rejected lost twin as required | PASS |
| Rollback | Every restored digest matched original fb3b8d48… | Omit restoration | Rejected incomplete rollback as required | PASS |
| Release support | Controlled trial only | Untagged second input | Correctly withheld support | FAIL |

## Exit gate & known-bad control log (Pass 3)

[Independent reproduction](https://github.com/ndx-au/sre-init/issues/14#issuecomment-7675172711) at `87abb95`. Native and Copier updates passed four controlled trials and rejected twelve bad fixtures. F01 and F02 remain external or prerequisite blockers.

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
|---|---|---|---|---|
| Preview | Native and Copier each previewed seven and nine paths using v0.4.0 and 87abb95 | Hide one path | All four rejected incomplete preview | PASS |
| Preservation | Explicit resolution, unaffected bytes unchanged, no diff on repeat, 11 tests passed each time | Overwrite customized twin | All four rejected lost customization | PASS |
| Rollback | Four restorations matched fb3b8d48… | Omit one file | All four rejected incomplete rollback | PASS |
| Qualification | Controlled revision pair only | Count an untagged target as a release | Withheld approval. Only v0.4.0 exists and P01 remains open | FAIL |
