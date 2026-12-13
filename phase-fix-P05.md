# Phase Fix Ledger — P05

- **Phase:** P05 — Evaluate upgrades on customized projects
- **Pass:** 2
- **Reviewed UTC:** 2026-12-13T15:30:58Z
- **Reviewed revision:** `d2087af69967ab883a67b6418b0f7e53a51b41a9` (auto/review05)
- **Verdict:** NEEDS_FIXES
- **Summary:** 2 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
|---|---|---|---|---|---|
| P05-S01 | #12 | CLOSED | d2087af | PASS | Native and Copier produced identical contents in both scenarios. |
| P05-S02 | #13 | OPEN | d2087af | FAIL | Missing second released tag. |
| P05-S03 | #14 | OPEN | d2087af | FAIL | [Independent evidence](https://github.com/ndx-au/sre-init/issues/14#issuecomment-7674959117) awaits both qualifications. |

## Open findings

- [ ] **F01** (Blocker) — **Slice:** P05-S02 (#13) · **Ref:** Release pair
  - **First seen:** Pass 1 (c87f618) · **Last checked:** Pass 2 (d2087af)
  - **Defect:** Only one template tag is published.
  - **Reproduce:** Run `git ls-remote --tags origin`.
  - **Expected vs observed:** Two release inputs required. Only v0.4.0 and its peeled commit appeared.
  - **Required to close:** Repeat the [trial](docs/decisions/kit-upgrades.md) on two released tags with changed core agent contents. Record all controls and hashes on [#13](https://github.com/ndx-au/sre-init/issues/13).
- [ ] **F02** (Blocker) — **Slice:** P05-S03 (#14) · **Ref:** P01 prerequisite
  - **First seen:** Pass 1 (c87f618) · **Last checked:** Pass 2 (d2087af)
  - **Defect:** P01 qualification remains open.
  - **Reproduce:** Inspect [#7](https://github.com/ndx-au/sre-init/issues/7) and its prerequisite #6.
  - **Expected vs observed:** Closed with full support matrix required. Both open pending the minimum binary.
  - **Required to close:** Verify P01 and repeat P05 review on the qualified versions.

## Verified fixed (awaiting full phase clearance)

None through pass 2.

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
