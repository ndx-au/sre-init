# Phase Fix Ledger — P01

- **Phase:** P01 — Make support claims reproducible in CI
- **Pass:** 2
- **Reviewed UTC:** 2026-12-13T15:30:58Z
- **Reviewed revision:** `d2087af69967ab883a67b6418b0f7e53a51b41a9` (auto/review05)
- **Verdict:** NEEDS_FIXES
- **Summary:** 1 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
|---|---|---|---|---|---|
| P01-S01 | #4 | CLOSED | d2087af | PASS | [Hosted Catalog run](https://github.com/ndx-au/sre-init/actions/runs/49127293175) passed via dispatch. PR trigger configured. |
| P01-S02 | #5 | CLOSED | d2087af | PASS | Both available builds validated and tested all 18 kits. |
| P01-S03 | #6 | OPEN | d2087af | FAIL | Missing minimum release. |
| P01-S04 | #7 | OPEN | d2087af | FAIL | [Independent evidence](https://github.com/ndx-au/sre-init/issues/7#issuecomment-7674959112) awaits F01. |

## Open findings

- [ ] **F01** (Blocker) — **Slice:** P01-S03 (#6) · **Ref:** Minimum and current release matrix
  - **First seen:** Pass 1 (c87f618) · **Last checked:** Pass 2 (d2087af)
  - **Defect:** External qualification lacks the minimum declared in manifest.yaml. Only v0.3.1 appeared among upstream v0.3 tags.
  - **Reproduce:** Run `python3 scripts/qualify.py /path/to/current/sndev` with v0.5.0.
  - **Expected vs observed:** The gate requires v0.3.0 and v0.5.0. It correctly exited 2 on v0.5.0 alone.
  - **Required to close:** Obtain verified v0.3.0, run the full [support matrix](SUPPORT.md), attach both passing reports to [#6](https://github.com/ndx-au/sre-init/issues/6) and repeat independent review.

## Verified fixed (awaiting full phase clearance)

None through pass 2.

## Exit gate & known-bad control log (Pass 1)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
|---|---|---|---|---|
| Public catalog | Python 3.12.13, PyYAML 6.0.3, scripts/catalog.py | Malformed YAML, omitted agent.lua.md, duplicate kit in separate archives | All rejected as expected, exit 1 | PASS |
| Inspection | v0.5.0 and checkpoint 180f7ba each installed 5/5/2/1 individually, 13 combined plus 5 manual. Each passed 55 baseline and 151 WordPress tests, no skips. | Assertion failure then separate load error per SUPPORT.md | Both exited 1 and reported all 18 kits including later sn.tools-http as expected | PASS |
| Releases | Current alone passed baseline | Omit v0.3.0 | Correct rejection, no complete positive pair | FAIL |

## Exit gate & known-bad control log (Pass 2)

[Independent reproduction](https://github.com/ndx-au/sre-init/issues/7#issuecomment-7675056109) at `d2087af`. Each available CLI passed 55 baseline and 152 WordPress tests. Six negative controls failed as required. P01 F01 remains open because no v0.3.0 release was available.

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
|---|---|---|---|---|
| Public catalog | Python 3.12.13, PyYAML 6.0.3, scripts/catalog.py | Malformed YAML, omitted agent.lua.md, duplicate kit in separate archives | All rejected as expected, exit 1 | PASS |
| Inspection | v0.5.0 and checkpoint 180f7ba each installed 5/5/2/1 individually, 13 combined plus 5 manual. Each passed 55 baseline and 152 WordPress tests, no skips. | Assertion failure then separate load error per SUPPORT.md with a newline before the new test | Both exited 1 and reported all 18 kits including later sn.tools-http as expected | PASS |
| Releases | Current alone passed baseline | Omit v0.3.0 | Correct rejection, no complete positive pair | FAIL |
