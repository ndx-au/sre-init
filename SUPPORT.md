# Sentinel compatibility checks

The manifest declares a minimum of v0.3.0. The M0 release decision remains open until **both** the minimum and current supported release pass. A development build provides diagnostic evidence only. WordPress support also requires independent M1 qualification.

| Harness | Catalog | 15 non-WordPress suites | WordPress |
|---|---|---|---|
| v0.3.0 | Pending licensed binary | Unverified | Unverified |
| v0.5.0 | 13 bundled + 5 manual installed | 55 passed, 0 failed, 0 skipped, all validated | Unqualified |
| checkpoint/security-baseline-2026-10-26-86-g180f7ba | 13 bundled + 5 manual installed | 55 passed, 0 failed, 0 skipped, all validated | Unqualified |

These are P01 observations on the catalog at [c8b10de](https://github.com/ndx-au/sre-init/tree/c8b10de). See [the qualification issue](https://github.com/ndx-au/sre-init/issues/6) for evidence and outstanding versions. Recheck the candidate revision before each release.

## Public checks

Run `python3 -m pip install PyYAML==6.0.3` in a disposable Python 3.12 environment, then `python3 scripts/catalog.py`. Pull requests use the same checks for manifest membership, YAML syntax and production Lua companions.

## Licensed runs

On a trusted revision, obtain authorized Sentinel builds and verify their release checksums before execution. The current supported build is the [v0.5.0 developer CLI](https://github.com/ndx-au/sentinel/releases/tag/v0.5.0). Update the CURRENT constant in [the runner](scripts/qualify.py) and this table together when changing releases. The runner uses temporary projects and clean homes. Keep tokens and cloud credentials out of the command and the project. Use the harness vault for any external service setup.

```bash
# Diagnostic only, one or more available binaries
python3 scripts/qualify.py --inspect /path/to/current/sndev

# M0 release check, both exact versions required
python3 scripts/qualify.py /path/to/minimum/sentinel /path/to/current/sndev
```

Capture the revision, binary checksums, command, exit status and per-kit output on the qualification issue. Each run checks separate bundle installs followed by one combined install with five manual copies. It validates and tests each installed kit separately, including kits after a failing suite. Validation failure, an empty or skipped suite, a load or test failure in the non-WordPress set, fewer than 55 passes, or a missing installation blocks M0. WordPress validation and suite results are reported independently.

## Reproducing failure controls

Start each case in a separate disposable archive of the candidate revision. Run the same single-build inspection after each edit. Expect nonzero status, a failure for sn.core-agent and a result for sn.tools-http later in the output.

- Add `function test_control() sn.test.eq(1, 2) end` to kits/sn.core-agent/fl/assistant_test.lua.
- Insert `error("load control")` as the first line of kits/sn.core-agent/md/agent.lua.

On a clean archive run the release command with only the current build and no inspection flag. Expect nonzero status naming both required versions.
