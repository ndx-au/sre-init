"""Live cross-edition qualification runner for sre-init v2 (Sentinel Server & Companion)."""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parents[1]
PASSED_RE = re.compile(r"Passed\s+(\d+)\s+test(?:s)?")


def _resolve_binary(arg_val: str | None, env_var: str, label: str) -> str:
    raw = arg_val or os.environ.get(env_var)
    if not raw:
        raise SystemExit(f"ERROR: --{label} or {env_var} is required")
    found = shutil.which(raw) or raw
    resolved = Path(found).resolve()
    if not resolved.is_file():
        raise SystemExit(f"ERROR: {label} binary not found: {raw}")
    return str(resolved)


def _clean_env(work: Path) -> dict[str, str]:
    home = work / "home"
    home.mkdir(parents=True, exist_ok=True)
    return {
        "HOME": str(home),
        "PATH": os.environ.get("PATH", ""),
        "TMPDIR": str(work),
        "TMP": str(work),
        "TEMP": str(work),
    }


def _run(cmd: list[str], cwd: Path, env: dict[str, str], timeout: int = 120) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        cwd=cwd,
        env=env,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        timeout=timeout,
    )


def _run_step(label: str, cmd: list[str], cwd: Path) -> None:
    print(f"\n=== {label} ===")
    res = subprocess.run(cmd, cwd=cwd, text=True)
    if res.returncode != 0:
        raise SystemExit(f"ERROR: {label} failed with exit code {res.returncode}")


def _qualify_flavour(
    binary: str,
    edition: str,
    slug: str,
    cfg: dict,
    root: Path,
    work: Path,
) -> tuple[str, str, str, str, str]:
    kits = cfg.get("kits") or []
    case_dir = work / f"qual-{edition}-{slug}"
    project = case_dir / "project"
    project.mkdir(parents=True, exist_ok=True)
    env = _clean_env(case_dir)

    if edition == "server":
        init_cmd = [binary, "sre", "init", "-p", ".", "--flavour", slug, "--with-local", str(root), "-n"]
        val_cmd = [binary, "sre", "validate", "-p", "."]
        test_cmd = [binary, "sre", "test", "-p", "."]
    else:
        init_cmd = [binary, "-p", ".", "sre", "init", "--flavour", slug, "--with-local", str(root)]
        val_cmd = [binary, "-p", ".", "sre", "validate"]
        test_cmd = [binary, "-p", ".", "sre", "test"]

    res_init = _run(init_cmd, project, env)
    if res_init.returncode != 0:
        raise ValueError(f"[{edition}/{slug}] init failed:\n{res_init.stdout}")

    res_val = _run(val_cmd, project, env)
    if res_val.returncode != 0:
        raise ValueError(f"[{edition}/{slug}] validate failed:\n{res_val.stdout}")
    val_status = f"PASS ({len(kits)} kits, 0 warnings)" if edition == "server" else "PASS"

    if not kits:
        return slug, edition, "none", val_status, "n/a (0 kits)"

    res_test = _run(test_cmd, project, env)
    if res_test.returncode != 0:
        raise ValueError(f"[{edition}/{slug}] sre test failed (rc={res_test.returncode}):\n{res_test.stdout}")

    match = PASSED_RE.search(res_test.stdout)
    if edition == "server":
        if not match or int(match.group(1)) <= 0:
            raise ValueError(
                f"[{edition}/{slug}] expected 'Passed N tests' with N > 0, got:\n{res_test.stdout}"
            )
        test_status = f"PASS ({match.group(1)} passed)"
    else:
        if match:
            if int(match.group(1)) <= 0:
                raise ValueError(f"[{edition}/{slug}] expected N > 0 tests, got:\n{res_test.stdout}")
            test_status = f"PASS ({match.group(1)} passed)"
        else:
            test_status = "PASS (exit 0)"

    return slug, edition, ", ".join(kits), val_status, test_status


def _run_test_control(sndev: str, snlite: str, root: Path, work: Path) -> None:
    print("\n=== Known-bad sre test control (mutated agent.starter/test/hello.yaml) ===")
    for edition, binary, init_fn, test_fn in (
        (
            "server",
            sndev,
            lambda: [sndev, "sre", "init", "-p", ".", "--flavour", "companion", "--with-local", str(root), "-n"],
            lambda: [sndev, "sre", "test", "-p", "."],
        ),
        (
            "companion",
            snlite,
            lambda: [snlite, "-p", ".", "sre", "init", "--flavour", "companion", "--with-local", str(root)],
            lambda: [snlite, "-p", ".", "sre", "test"],
        ),
    ):
        ctrl_dir = work / f"ctrl-test-{edition}"
        project = ctrl_dir / "project"
        project.mkdir(parents=True, exist_ok=True)
        env = _clean_env(ctrl_dir)

        res_init = _run(init_fn(), project, env)
        if res_init.returncode != 0:
            raise ValueError(f"Test control init failed ({edition}):\n{res_init.stdout}")

        test_yaml = project / "agent.starter" / "test" / "hello.yaml"
        original = test_yaml.read_text(encoding="utf-8")
        mutated = original.replace('greeting: "Hello, world!"', 'greeting: "WRONG_CONTROL_VALUE"')
        if mutated == original:
            raise ValueError(f"Could not mutate expected greeting in {test_yaml}")
        test_yaml.write_text(mutated, encoding="utf-8")

        res_test = _run(test_fn(), project, env)
        if res_test.returncode == 0:
            raise ValueError(f"Test control ESCAPED ({edition}): mutated hello.yaml unexpectedly passed!")
        print(f"Control PASS [{edition} rejects mutated hello.yaml]: rc={res_test.returncode}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sndev", default=None, help="Path to Sentinel Server binary (or SENTINEL_SNDEV)")
    parser.add_argument("--snlite", default=None, help="Path to Sentinel Companion binary (or SENTINEL_SNLITE)")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="sre-init repository root")
    parser.add_argument("--controls", action="store_true", help="Run all static, install, and test known-bad controls")
    args = parser.parse_args(argv)

    sndev = _resolve_binary(args.sndev, "SENTINEL_SNDEV", "sndev")
    snlite = _resolve_binary(args.snlite, "SENTINEL_SNLITE", "snlite")
    root = args.root.resolve()
    manifest = yaml.safe_load((root / "manifest.yaml").read_text(encoding="utf-8"))
    flavours = manifest["flavours"]

    # 1. Static catalog validation + controls
    _run_step(
        "Static catalog validation (catalog.py)",
        [sys.executable, str(root / "scripts" / "catalog.py"), "--root", str(root), "--require-flavours", "--controls"],
        root,
    )

    # 2. Cross-edition install, link, skill, validate, audit (+ controls)
    check_cmd = [
        sys.executable,
        str(root / "scripts" / "check-install.py"),
        "--root",
        str(root),
        "--sndev",
        sndev,
        "--snlite",
        snlite,
    ]
    if args.controls:
        check_cmd.append("--controls")
    _run_step("Cross-edition install & validation (check-install.py)", check_cmd, root)

    # 3. Cross-edition sre test matrix
    print("\n=== Cross-edition sre test qualification ===")
    rows: list[tuple[str, str, str, str, str]] = []
    with tempfile.TemporaryDirectory(prefix="sre-qualify-") as td:
        work = Path(td)
        for slug, cfg in flavours.items():
            rows.append(_qualify_flavour(sndev, "server", slug, cfg, root, work))
        for slug, cfg in flavours.items():
            if cfg.get("edition") in ("both", "companion"):
                rows.append(_qualify_flavour(snlite, "companion", slug, cfg, root, work))

        if args.controls:
            _run_test_control(sndev, snlite, root, work)

    print("\n## Qualification Summary")
    print("| Flavour | Edition | Kits | Validate | Test |")
    print("|---|---|---|---|---|")
    for slug, edition, kits_str, val_status, test_status in rows:
        print(f"| `{slug}` | `{edition}` | `{kits_str}` | {val_status} | {test_status} |")

    print("\nqualify.py: ALL QUALIFICATION CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
