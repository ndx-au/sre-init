# Keep customized kit updates manual

**Decision** · Retain manual, staged upgrades. Do not add Copier to Sentinel's installation requirements or claim release-to-release support yet. See the [operator manual](../README.md) for project setup.

## Operator procedure

1. Identify the original kit revision and candidate revision. Record both commit IDs alongside the project's `sre_init_version`. If the original source is unknown, stop before replacing files.
2. In a disposable project, save an exact copy of the customized kit and record its file hashes. Keep unrelated edits in the comparison. Exclude runtime state and credentials from the copy.
3. Stage the candidate elsewhere. Compare original, customized and proposed files. Use `git merge-file -p local.lua original.lua proposed.lua` to inspect a three-way merge. Review the Markdown twin separately. Resolve conflicts explicitly and inspect every addition, deletion and overwrite before applying the staged changes.
4. Run `sentinel sre validate -p .` and `sentinel sre test sn.core-agent -p .` from the disposable SRE root. Substitute each affected kit. Require zero warnings, failures and skips. Verify hashes of unrelated files. Repeating the resolved update must produce an empty diff.
5. Restore the saved kit, including removal of newly introduced files. Verify all original hashes. Hold the upgrade if any check fails.

## Evidence and tradeoffs

The trial compared the core agent from `v0.4.0` (`287ffe7`) with `733980e`, an untagged revision. Both methods staged seven real changes. A second run injected overlapping changes at the start of `md/agent_memory.lua` and its twin. The nine-path preview included both conflicts. The fixture kept the operator policy followed by the incoming content. Real policy conflicts require operator judgment.

Both methods produced identical kit and unrelated binary contents. All four runs passed validation and 11 tests on Sentinel v0.5.0, repeated without changes and restored the initial hashes. Each rejected a missing preview entry, overwritten twin and incomplete rollback. The check covers file paths and bytes in the trial scope. Permissions, runtime migration, other profiles and a second published version remain outside this evidence.

Native staging uses Git and the original sources. Copier also requires answers metadata, template history and a Git-tracked project. Its update worker ordinarily disables signing for temporary commits. The trial pins Copier 9.19.1 and substitutes a signed commit helper. Maintaining that adapter offers little benefit for a static kit.

## Reproduce in the source checkout

Use a clean NDX Agent shell with SSH signing, Git, Python 3.11, uv and a licensed Sentinel CLI. Set `TMPDIR` to a dedicated scratch directory. The trial uses local signed fixture tags inside disposable repositories. It never publishes them.

```sh
export UV_CACHE_DIR="$TMPDIR/uv-cache"
uv venv "$TMPDIR/trial-env"
uv pip install --python "$TMPDIR/trial-env/bin/python" copier==9.19.1
"$TMPDIR/trial-env/bin/python" scripts/upgrade-trial.py v0.4.0 733980e --sentinel sentinel
```

For release qualification repeat the comparison using two published tags whose core agent differs. Retain tag IDs, hashes, preview paths, results and independent review before changing the support policy.
