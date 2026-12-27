# Sentinel Compatibility & Qualification (v2 — M7+)

`manifest.yaml` (`schema_version: 2`, `version: "2.0.0"`) declares `requires_harness: ">=0.6.0"` (Sentinel M7+: `flowcatalog`/`flowrun`/`flowtest`, Control v2, and unified `--flavour` CLI across Server and Companion).

Pre-M7 harnesses (`v0.3.0`–`v0.5.0`) and legacy WordPress flavours are retired from the v2 baseline (see [ADR 0003](docs/decisions/0003-multi-flavour-monorepo.md)).

## Observed v2 Qualification Matrix

Qualified on **2026-12-27** against freshly built Sentinel Server (`sndev`) and Sentinel Companion (`snlitedev`) from `ndx-au/sentinel` branch `feat/sre-init-flavours` (PR #159, revision `375d0773`):

| Flavour | Edition | Kits | `sre validate` | `sre test` | Companion `audit` |
|---|---|---|---|---|---|
| `bare` | `server` (`sndev`) | `none` | PASS (`0 kit(s)`, `0 warning(s)`) | n/a (`0 kits`) | n/a |
| `companion` | `server` (`sndev`) | `agent.starter` | PASS (`1 kit(s)`, `0 warning(s)`) | PASS (`6 passed`) | n/a |
| `server-ops` | `server` (`sndev`) | `sn.ops-starter` | PASS (`1 kit(s)`, `0 warning(s)`) | PASS (`4 passed`) | n/a |
| `fcms` | `server` (`sndev`) | `sn.fcms-site` | PASS (`1 kit(s)`, `0 warning(s)`) | PASS (`4 passed`) | n/a |
| `bare` | `companion` (`snlitedev`) | `none` | PASS (`SRE validation passed`) | n/a (`0 kits`) | PASS (`exit 0`) |
| `companion` | `companion` (`snlitedev`) | `agent.starter` | PASS (`SRE validation passed`) | PASS (`exit 0`) | PASS (`exit 0`) |

All 4 flavours passed `--list-flavours` (0 files written), exact kit & `.claude/skills/<name>/SKILL.md` composition, and 0 broken Markdown links.

## Public Static Checks (CI)

Hosted GitHub Actions (`.github/workflows/catalog.yml`) runs the static M7+ catalog validator and all 6 synthetic known-bad controls on every push and pull request:

```bash
python3 -m pip install PyYAML==6.0.3
python3 scripts/catalog.py --require-flavours --controls
```

## Live Cross-Edition Qualification

With authorized Sentinel Server (`sndev` / `sentinel`) and Companion (`snlitedev` / `snlite`) binaries:

```bash
# Install, link/skill, validate, audit, and 5 install known-bad controls
python3 scripts/check-install.py --controls --sndev /path/to/sndev --snlite /path/to/snlitedev

# Full qualification: static catalog + check-install + sre test matrix + mutated test control
python3 scripts/qualify.py --controls --sndev /path/to/sndev --snlite /path/to/snlitedev
```

### Automated Known-Bad Controls (`--controls`)

1. **Edition guard (`server-ops` & `fcms` on Companion):** `snlitedev -p <dir> sre init --flavour server-ops` and `--flavour fcms` fail closed with an edition error and write 0 files.
2. **Unknown flavour:** `--flavour does-not-exist` fails on both `sndev` and `snlitedev` with 0 files written.
3. **Pre-M7 flow syntax:** Seeding `function main()` in `kits/agent.starter/fl/hello.lua` fails `sndev sre init --flavour companion`.
4. **Broken Markdown link:** Appending `[Missing](docs/missing-control.md)` to `flavours/bare/README.md` fails `check-install.py` link verification.
5. **Mutated test assertion:** Mutating the expected greeting in `agent.starter/test/hello.yaml` fails both `sndev sre test -p .` and `snlitedev -p . sre test`.
