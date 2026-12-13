"""Run the licensed Sentinel support matrix on a trusted checkout."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

from catalog import ROOT, check_source

# Update with the supported release and provenance in SUPPORT.md.
CURRENT = "v0.5.0"
SUMMARY = re.compile(r"^Tests: (\d+) passed, (\d+) failed, (\d+) skipped$", re.M)


def run(binary, directory, *args):
    env = {"HOME": str(directory.parent / "home"), "PATH": os.environ["PATH"],
           "TMPDIR": str(directory.parent)}
    try:
        result = subprocess.run([binary, *args], cwd=directory, env=env, text=True,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
    except (OSError, subprocess.TimeoutExpired) as error:
        return False, str(error)
    return result.returncode == 0, result.stdout


def install(binary, work, profiles, bundles):
    project = work / "project"
    project.mkdir(parents=True)
    (work / "home").mkdir()
    names = ",".join(profiles)
    ok, output = run(binary, project, "sre", "init", "-p", ".", "--with-local",
                     str(ROOT), "--with-bundle", names, "-n")
    expected = {kit for name in profiles for kit in bundles[name]["kits"]}
    actual = {file.parent.name for file in project.glob("*/kit.yaml")}
    if not ok or actual != expected:
        print(f"Install failed for {names}: expected {sorted(expected)}, got {sorted(actual)}")
        if not ok:
            print(output)
        return project, False
    print(f"Installed {names} ({len(actual)} kits)")
    return project, True


def validate(binary, project, count, *kits):
    ok, output = run(binary, project, "sre", "validate", *kits, "-p", ".")
    return ok and any(line.startswith(f"Validated {count} kit(s) with ") for line in output.splitlines())


def suite(binary, project, kit):
    valid = validate(binary, project, 1, kit)
    ok, output = run(binary, project, "sre", "test", kit, "-p", ".")
    summaries = SUMMARY.findall(output)
    if len(summaries) != 1:
        reason = next((line for line in output.splitlines() if "Error:" in line), "missing test summary")
        return False, 0, f"{kit} | {'OK' if valid else 'FAIL'} | load/run error ({reason})"
    passed, failed, skipped = map(int, summaries[0])
    good = valid and ok and passed > 0 and failed == skipped == 0
    row = f"{kit} | {'OK' if valid else 'FAIL'} | {passed} | {failed} | {skipped}"
    return good, passed, row


def inspect_build(binary, manifest):
    bundles = manifest["bundles"]
    manual = manifest["unbundled_kits"]
    wp = set(bundles["wp-central"]["kits"] + bundles["wp-edge"]["kits"])
    kits = sorted(manual + [kit for bundle in bundles.values() for kit in bundle["kits"]])
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        (work / "home").mkdir()
        (work / "version").mkdir()
        ok, output = run(binary, work / "version", "version")
        match = re.fullmatch(r"sentinel version (\S+)", output.strip())
        if not ok or not match:
            raise ValueError(f"cannot identify {binary}: {output}")
        version = match[1]
        print(f"\n## {version}")
        installs_ok = True
        baseline_ok = True
        wp_ok = True
        for profile, bundle in bundles.items():
            project, installed = install(binary, work / profile, [profile], bundles)
            installs_ok &= installed
            valid = validate(binary, project, len(bundle["kits"]))
            print(f"Validation {profile}: {'OK' if valid else 'FAIL'}")
            if profile.startswith("wp-"):
                wp_ok &= valid
            else:
                baseline_ok &= valid

        project, combined = install(binary, work / "combined", list(bundles), bundles)
        for name in manual:
            shutil.copytree(ROOT / "kits" / name, project / name)
        print("\nKit | Validation | Passed | Failed | Skipped")
        print("--- | --- | --- | --- | ---")
        total = passed = 0
        for name in kits:
            good, count, row = suite(binary, project, name)
            print(row)
            if name in wp:
                wp_ok &= good
            else:
                total += 1
                passed += count
                baseline_ok &= good
        good = installs_ok and combined and baseline_ok and total == 15 and passed >= 55
        print(f"\nM0 {version}: {'PASS' if good else 'FAIL'} ({total} suites, {passed} passed)")
        print(f"WordPress checks: {'PASS' if wp_ok and combined and installs_ok else 'FAIL'} "
              "(support requires M1)")
        return version, good


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binaries", nargs="+", help="Sentinel CLI paths")
    parser.add_argument("--inspect", action="store_true", help="diagnostic run without release approval")
    args = parser.parse_args()
    manifest = check_source()
    minimum = "v" + manifest["requires_harness"].removeprefix(">=")
    results = {}
    for name in args.binaries:
        binary = str(Path(shutil.which(name) or name).resolve())
        version, good = inspect_build(binary, manifest)
        if version in results:
            parser.error(f"duplicate build {version}")
        results[version] = good
    if args.inspect:
        print("Inspection only. No support qualification.")
    else:
        required = {minimum, CURRENT}
        if set(results) != required:
            parser.error(f"expected exactly {sorted(required)}, received {sorted(results)}")
    if not all(results.values()):
        raise SystemExit("M0 checks failed")
    if not args.inspect:
        print("M0 support matrix passed")


if __name__ == "__main__":
    main()
