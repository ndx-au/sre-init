# Phase Fix Ledger — P03

- **Phase:** `P03` — Live cross-edition qualification (`sndev` & `snlitedev`) and release readiness
- **Pass:** 1
- **Reviewed UTC:** 2026-12-27T08:11:00Z
- **Reviewed revision:** `23688938e25b372c7b0c0d1c4a4ecf4c3130bd81` (`feat/v2-multi-flavour-overhaul`, PR #34)
- **Verdict:** `NEEDS_FIXES`
- **Summary:** 1 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| `P03-S01` | `#31` | CLOSED (`completed`) | `fd74070` / `2368893` | PASS | `check-install.py` and `qualify.py` pass all clean-room checks and controls on `sndev` and `snlitedev` (`375d077`). |
| `P03-S02` | `#32` | OPEN (reopened) | `2368893` | FAIL | Local qualification, docs, and hygiene pass, but PR #34 hosted `CodeQL` check-run fails with 2 high-severity alerts (`F01`). |
| `P03-S03` | `#33` | OPEN | `2368893` | BLOCKED | Blocked on `F01` (`#32`). |

## Open findings

- [ ] **F01** (`Major`) — **Slice:** `P03-S02` (`#32`) · **Ref:** `scripts/catalog.py:352`, `scripts/catalog.py:461` (PR #34 `CodeQL` check)
  - **First seen:** Pass 1 (`2368893`) · **Last checked:** Pass 1 (`2368893`)
  - **Defect:** Hosted GitHub Actions `CodeQL` code-scanning check on PR #34 fails (`conclusion: failure`) with 2 high-severity `Clear-text logging of sensitive information` alerts on `scripts/catalog.py:352` and `scripts/catalog.py:461` because CodeQL taints validation error strings containing the retired API token name (`ctx.secret`) as sensitive data.
  - **Reproduce:** `gh pr checks 34 --repo ndx-au/sre-init` and inspect the `CodeQL` check-run annotations on commit `23688938e25b372c7b0c0d1c4a4ecf4c3130bd81`.
  - **Expected vs observed:** Expected all PR #34 hosted CI checks (`Catalog/catalog`, `CodeQL/Analyze`, `CodeQL`) to pass; observed `CodeQL` failing with 2 high-severity alerts (`scripts/catalog.py:352` and `scripts/catalog.py:461`).
  - **Required to close:** Eliminate the CodeQL taint path in `scripts/catalog.py` (e.g., avoid printing raw tainted token strings or decouple the retired-token identifier from sensitive-keyword taint in error formatting), re-run `scripts/catalog.py --require-flavours --controls`, push to `feat/v2-multi-flavour-overhaul`, and confirm `gh pr checks 34 --repo ndx-au/sre-init` is 100% green.

## Exit gate & known-bad control log (Pass 1)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Static catalog (`catalog.py`) | `Catalog OK` on `2368893` | 6 built-in controls (`--controls`) | All 6 rejected with expected diagnostics | PASS |
| Cross-edition install (`check-install.py`) | All 4 Server + 2 Companion flavours pass init, validate, links, skills, audit | 5 built-in controls (`--controls`) | All 5 rejected (`rc=1`, 0 files written on edition/unknown controls) | PASS |
| Cross-edition test (`qualify.py`) | `companion` (6), `server-ops` (4), `fcms` (4), `snlitedev` (`exit 0`) | Mutated `agent.starter/test/hello.yaml` on both binaries | Both rejected (`rc=1`) | PASS |
| Challenge 1 (`server-ops` test control) | `server-ops` passes 4 tests | Mutated `sn.ops-starter/test/health_check.yaml` (`ok: true` → `ok: false`) | Rejected (`rc=1`) | PASS |
| Challenge 2 (`snlitedev` edition guard) | `bare` & `companion` pass on `snlitedev` | `snlitedev -p $JOB_DIR/bad-fcms sre init --flavour fcms` | Rejected (`rc=1`), `bad-fcms` empty/non-existent | PASS |
| Challenge 3 (Public-repo hygiene) | `git ls-files` scan for `.lan`, `100.64.`, hostnames, secrets | n/a | 0 leaks found | PASS |
| Hosted CI (PR #34) | `Catalog/catalog`, `CodeQL/Analyze (actions)`, `CodeQL/Analyze (python)` PASS | n/a | `CodeQL` check-run FAILED (2 high alerts on `scripts/catalog.py:352,461`) | FAIL (`F01`) |
