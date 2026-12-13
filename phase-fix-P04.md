# Phase Fix Ledger — P04

- **Phase** P04 — Qualify the full WordPress workflow
- **Pass** 1
- **Reviewed UTC** 2026-12-13T15:49:46Z
- **Reviewed revision** `8833bac052d2dbd3212cb5209304fd130bc1ddf9` (`auto/review04`)
- **Verdict** NEEDS_FIXES
- **Summary** 4 open · 0 verified fixed · 0 regressed

## Slice audit

| Slice | Issue | GitHub state | Tested rev | Status | Notes |
| --- | --- | --- | --- | --- | --- |
| P04-S01 | #18 | OPEN | 8833bac | FAIL | [Reopened for navigation regression](https://github.com/ndx-au/sre-init/issues/18#issuecomment-7675254580). The trial checker passed. |
| P04-S02 | #19 | OPEN | 8833bac | FAIL | [Live evidence](https://github.com/ndx-au/sre-init/issues/19#issuecomment-7675346671) |
| P04-S03 | #20 | OPEN | 8833bac | FAIL | [Independent review](https://github.com/ndx-au/sre-init/issues/20#issuecomment-7675347034) awaits fixes and prerequisite acceptance. |

## Open findings

- [ ] **F01** (Major) — P04-S01 (#18) · `kits/sn.wp-edge/tp/listing.gohtml:7,16`, `kits/sn.wp-preview/tp/listing.gohtml:7,12,26` and sibling templates
  - **First seen** Pass 1 (8833bac) · **Last checked** Pass 1 (8833bac)
  - **Defect** The changed relative links lose the kit name on bare kit pages.
  - **Reproduce** Install Edge and Preview on v0.5.0, seed a published post and page, visit `/kt/sn/wp-edge` and `/kt/sn/wp-preview` without trailing slashes and follow the stylesheet and any post or Home links in the rendered HTML.
  - **Expected vs observed** CSS and navigation should stay inside the serving kit. Browser URL resolution emitted `/kt/sn/pb/styles.css`, `/kt/sn/post?slug=marker` and `/kt/sn/listing`. These returned HTTP 200 with JSON errors. The bare entry may select different templates across starts. Named pages and trailing-slash entries resolved correctly.
  - **Required to close** Use the serving kit identity (for example ctx.kit.name as a page variable) for links, including after Preview assets are promoted to Edge. Test bare, trailing-slash and explicit routes with content type and marker checks. Demonstrate rejection of a stripped kit prefix.
- [ ] **F02** (Blocker) — P04-S03 (#20) · P03 exit
  - **First seen** Pass 1 (8833bac) · **Last checked** Pass 1 (8833bac)
  - **Defect** P03 acceptance remains open.
  - **Reproduce** Check [#17](https://github.com/ndx-au/sre-init/issues/17) and [P03 F02](phase-fix-P03.md).
  - **Expected vs observed** P04 requires an accepted P03. P03 F03 is open and the P02 matrix lacks v0.3.0 evidence.
  - **Required to close** Resolve upstream gates and independently confirm completion before accepting P04. Leave support unqualified.

- [ ] **F03** (Major) — P04-S01 (#18) · `scripts/check-wp-trial.py:66–77`, `docs/wordpress-trial.md:57–59`
  - **First and last seen** Pass 1 (8833bac)
  - **Defect** The checker accepts one successful cron ID even when another worker in the same recovery fails.
  - **Reproduce** After two reloads, create the interrupted update and deletion. Compare the single ID in the report with every Edge reconciliation trigger in the same window and fetch each result through `GET /ex/{id}`.
  - **Expected vs observed** [Observed reports](https://github.com/ndx-au/sre-init/issues/18#issuecomment-7675323701) passed despite SQLite contention in the same window. The 15:45 scheduled run reached cursor 18 but one of three executions failed. See [P03 F03](phase-fix-P03.md).
  - **Required to close** Record all scheduled IDs and match them to successful terminal results, progress and health. Reject a failed sibling and an omitted result through the same gate.
- [ ] **F04** (Major) — P04-S02 (#19) · `docs/wordpress-trial.md:49–59`
  - **First and last seen** Pass 1 (8833bac)
  - **Defect** Scheduled recovery was exercised, but evidence of a clean workflow including restored delivery is incomplete.
  - **Reproduce** Examine every worker during the live gap scenario. Compare the trial's callback sink, manual initial catch-up and hidden template span with the documented steps.
  - **Expected vs observed** One or more workers failed during the original scheduled trials. The sink exercised replay while direct callback delivery and restored redelivery were unverified. A hidden marker proved HTML changed but did not demonstrate a visible promotion.
  - **Required to close** After resolving contention, run two consecutive trials with complete execution records. Promote a visible marker. Use a disposable origin-reachable relay to the documented Edge route `/wh/sn-wp-edge/change` when reachable, confirm delivery, suspend it, restore it and verify repeated delivery preserves receipts and visible state. If blocked, record the exact external dependency and keep #19 open.

## Verified fixed (awaiting full phase clearance)

None.

## Exit gate & known-bad control log (Pass 1)

| Gate | Passing check | Known-bad control | Expected vs observed failure | Result |
| --- | --- | --- | --- | --- |
| Kit validation | Clean archive, v0.5.0 and g180f7ba each passed 55 baseline + 152 WordPress cases. PHP lint, delivery test and parity passed. | Zero-ID and failed inserts | Both suppressed delivery. | PASS |
| Vault | Active disposable instances passed preflight. | Fresh v0.5.0 Edge without passphrase | Required initialization message and no chained write. Both observed. | PASS |
| Evidence | Two-run fixture accepted. | Eight fixture mutations plus an example file passed as observed evidence | All rejected with the expected reasons. | PASS |
| Navigation | Both explicit listings linked to HTML with the seeded marker and text/css. Post and page views rendered correctly. | Bare entry without trailing slash | Checks detected invalid JSON responses in place of CSS and HTML. | FAIL |
| Scheduled recovery | Four successes at 15:48 UTC, cursor 26 to 30. | After another reload and gap, count all executions at 15:49. | Final cursor reached 34 but four of seven executions failed. Two consecutive clean cycles required. | FAIL |
| Stale content | Restoring the template rendered absence. | Suppressed recovery and retained title after deletion | The checker rejected missing recovery and stale rendering separately. | PASS |
