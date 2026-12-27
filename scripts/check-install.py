"""Cross-edition clean-room install, validation, link/skill, and control checks for sre-init v2."""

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
MD_LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")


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


def find_broken_links(project: Path) -> list[str]:
    broken: list[str] = []
    for name in ("README.md", "CLAUDE.md", "AGENTS.md"):
        doc = project / name
        if not doc.is_file():
            continue
        text = doc.read_text(encoding="utf-8")
        text = re.sub(r"```.*?```", "", text, flags=re.S)
        for match in MD_LINK_RE.finditer(text):
            target = match.group(1).strip().split()[0]
            if (
                not target
                or target.startswith("#")
                or re.match(r"^[a-zA-Z][a-zA-Z0-9+.-]*:", target)
            ):
                continue
            target_path = target.split("#", 1)[0].split("?", 1)[0]
            if not target_path:
                continue
            resolved = (doc.parent / target_path).resolve()
            if not resolved.exists():
                broken.append(f"{name}: {target}")
    return sorted(broken)


def check_list_flavours(binary: str, edition: str, root: Path, work: Path, expected_slugs: list[str]) -> None:
    empty_dir = work / f"list-{edition}"
    empty_dir.mkdir(parents=True, exist_ok=True)
    env = _clean_env(work / f"list-{edition}-env")
    cmd = [binary, "sre", "init", "--list-flavours", "--with-local", str(root)]
    res = _run(cmd, empty_dir, env)
    if res.returncode != 0:
        raise ValueError(f"{edition} --list-flavours failed (rc={res.returncode}):\n{res.stdout}")
    for slug in expected_slugs:
        if slug not in res.stdout:
            raise ValueError(f"{edition} --list-flavours output missing flavour '{slug}':\n{res.stdout}")
    written = list(empty_dir.iterdir())
    if written:
        raise ValueError(f"{edition} --list-flavours unexpectedly wrote files: {[p.name for p in written]}")
    print(f"[{edition}] --list-flavours OK ({', '.join(expected_slugs)}, 0 files written)")


def verify_installed_project(
    project: Path,
    flavour_slug: str,
    flavour_cfg: dict,
    edition: str,
    binary: str,
    env: dict[str, str],
) -> None:
    # 1. Required root files
    for req in ("sentinel.yaml", "README.md"):
        if not (project / req).is_file():
            raise ValueError(f"[{edition}/{flavour_slug}] missing required file: {req}")

    # 2. Exact kits
    expected_kits = sorted(flavour_cfg.get("kits") or [])
    actual_kits = sorted(p.parent.name for p in project.glob("*/kit.yaml"))
    if actual_kits != expected_kits:
        raise ValueError(
            f"[{edition}/{flavour_slug}] kit mismatch: expected {expected_kits}, got {actual_kits}"
        )

    # 3. Exact skills
    expected_skills = sorted(flavour_cfg.get("skills") or [])
    skills_dir = project / ".claude" / "skills"
    actual_skills = (
        sorted(p.parent.name for p in skills_dir.glob("*/SKILL.md"))
        if skills_dir.is_dir()
        else []
    )
    if actual_skills != expected_skills:
        raise ValueError(
            f"[{edition}/{flavour_slug}] skill mismatch: expected {expected_skills}, got {actual_skills}"
        )

    # 4. Relative Markdown links
    broken = find_broken_links(project)
    if broken:
        raise ValueError(f"[{edition}/{flavour_slug}] broken Markdown links: {broken}")

    # 5. sre validate
    if edition == "server":
        val_cmd = [binary, "sre", "validate", "-p", "."]
        res = _run(val_cmd, project, env)
        expected_line = f"Validated {len(expected_kits)} kit(s) with 0 warning(s)"
        if res.returncode != 0 or expected_line not in res.stdout:
            raise ValueError(
                f"[{edition}/{flavour_slug}] sre validate failed (rc={res.returncode}, "
                f"expected {expected_line!r}):\n{res.stdout}"
            )
        val_note = expected_line
    else:
        val_cmd = [binary, "-p", ".", "sre", "validate"]
        res = _run(val_cmd, project, env)
        if res.returncode != 0 or (
            "SRE validation passed" not in res.stdout
            and f"Validated {len(expected_kits)} kit(s) with 0 warning(s)" not in res.stdout
        ):
            raise ValueError(
                f"[{edition}/{flavour_slug}] snlite sre validate failed (rc={res.returncode}):\n{res.stdout}"
            )
        val_note = res.stdout.strip().splitlines()[-1] if res.stdout.strip() else "exit 0"

    # 6. Companion audit
    audit_note = ""
    if edition == "companion":
        audit_res = _run([binary, "-p", ".", "audit"], project, env)
        if audit_res.returncode != 0:
            raise ValueError(
                f"[{edition}/{flavour_slug}] snlite audit failed (rc={audit_res.returncode}):\n{audit_res.stdout}"
            )
        audit_note = ", audit OK"

    print(
        f"[{edition}/{flavour_slug}] OK: kits={actual_kits}, skills={actual_skills}, "
        f"links=0 broken, validate={val_note}{audit_note}"
    )


def init_and_verify(
    binary: str,
    edition: str,
    flavour_slug: str,
    flavour_cfg: dict,
    root: Path,
    work: Path,
) -> Path:
    case_dir = work / f"{edition}-{flavour_slug}"
    project = case_dir / "project"
    project.mkdir(parents=True, exist_ok=True)
    env = _clean_env(case_dir)
    if edition == "server":
        cmd = [binary, "sre", "init", "-p", ".", "--flavour", flavour_slug, "--with-local", str(root), "-n"]
    else:
        cmd = [binary, "-p", ".", "sre", "init", "--flavour", flavour_slug, "--with-local", str(root)]
    res = _run(cmd, project, env)
    if res.returncode != 0:
        raise ValueError(f"[{edition}/{flavour_slug}] sre init failed (rc={res.returncode}):\n{res.stdout}")
    verify_installed_project(project, flavour_slug, flavour_cfg, edition, binary, env)
    return project


def run_controls(sndev: str, snlite: str, root: Path, manifest: dict, work: Path) -> None:
    print("\n--- Running P03 known-bad controls ---")

    # Control 1 & 2: snlitedev rejects server-only flavours (server-ops, fcms) and writes 0 files
    for idx, server_flavour in enumerate(("server-ops", "fcms"), start=1):
        ctrl_dir = work / f"ctrl{idx}-{server_flavour}"
        target = ctrl_dir / "project"
        env = _clean_env(ctrl_dir)
        res = _run(
            [snlite, "-p", str(target), "sre", "init", "--flavour", server_flavour, "--with-local", str(root)],
            ctrl_dir,
            env,
        )
        if res.returncode == 0:
            raise ValueError(f"Control {idx} ESCAPED: snlite accepted server flavour '{server_flavour}'")
        low = res.stdout.lower()
        if "server" not in low and "edition" not in low and "companion" not in low:
            raise ValueError(
                f"Control {idx} failed without edition diagnostic for '{server_flavour}':\n{res.stdout}"
            )
        if target.exists() and any(target.iterdir()):
            raise ValueError(
                f"Control {idx} left files behind in {target}: {[p.name for p in target.iterdir()]}"
            )
        print(f"Control {idx} PASS [snlite rejects {server_flavour}]: rc={res.returncode}, 0 files written")

    # Control 3: unknown flavour rejected on BOTH sndev and snlitedev with 0 files written
    for edition, binary, cmd_builder in (
        ("server", sndev, lambda t: [sndev, "sre", "init", "-p", str(t), "--flavour", "does-not-exist", "--with-local", str(root), "-n"]),
        ("companion", snlite, lambda t: [snlite, "-p", str(t), "sre", "init", "--flavour", "does-not-exist", "--with-local", str(root)]),
    ):
        ctrl_dir = work / f"ctrl3-unknown-{edition}"
        target = ctrl_dir / "project"
        env = _clean_env(ctrl_dir)
        res = _run(cmd_builder(target), ctrl_dir, env)
        if res.returncode == 0:
            raise ValueError(f"Control 3 ESCAPED: {edition} accepted unknown flavour 'does-not-exist'")
        if target.exists() and any(target.iterdir()):
            raise ValueError(
                f"Control 3 ({edition}) left files behind in {target}: {[p.name for p in target.iterdir()]}"
            )
        print(f"Control 3 PASS [{edition} rejects unknown flavour]: rc={res.returncode}, 0 files written")

    # Control 4: scratch copy with pre-M7 `function main() end` in kits/agent.starter/fl/hello.lua fails sndev sre init
    ctrl4_dir = work / "ctrl4-prem7-flow"
    scratch_repo = ctrl4_dir / "repo"
    shutil.copytree(root, scratch_repo, ignore=shutil.ignore_patterns(".git"))
    (scratch_repo / "kits" / "agent.starter" / "fl" / "hello.lua").write_text(
        "function main()\n  return { ok = true }\nend\n",
        encoding="utf-8",
    )
    target4 = ctrl4_dir / "project"
    target4.mkdir(parents=True, exist_ok=True)
    env4 = _clean_env(ctrl4_dir)
    res4 = _run(
        [sndev, "sre", "init", "-p", ".", "--flavour", "companion", "--with-local", str(scratch_repo), "-n"],
        target4,
        env4,
    )
    if res4.returncode == 0:
        raise ValueError("Control 4 ESCAPED: sndev sre init accepted pre-M7 'function main()' flow")
    print(f"Control 4 PASS [pre-M7 flow rejected by sndev sre init]: rc={res4.returncode}")

    # Control 5: scratch copy with broken link appended to flavours/bare/README.md fails link verification
    ctrl5_dir = work / "ctrl5-broken-link"
    scratch_repo5 = ctrl5_dir / "repo"
    shutil.copytree(root, scratch_repo5, ignore=shutil.ignore_patterns(".git"))
    with (scratch_repo5 / "flavours" / "bare" / "README.md").open("a", encoding="utf-8") as fh:
        fh.write("\n[Missing](docs/missing-control.md)\n")
    try:
        init_and_verify(
            sndev,
            "server",
            "bare",
            manifest["flavours"]["bare"],
            scratch_repo5,
            ctrl5_dir,
        )
    except ValueError as exc:
        if "docs/missing-control.md" not in str(exc):
            raise ValueError(f"Control 5 failed with unexpected error: {exc}") from exc
        print(f"Control 5 PASS [broken Markdown link rejected]: {exc}")
    else:
        raise ValueError("Control 5 ESCAPED: broken Markdown link in flavours/bare/README.md was not rejected")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sndev", default=None, help="Path to Sentinel Server binary (or SENTINEL_SNDEV)")
    parser.add_argument("--snlite", default=None, help="Path to Sentinel Companion binary (or SENTINEL_SNLITE)")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="sre-init repository root")
    parser.add_argument("--controls", action="store_true", help="Run all 5 P03 known-bad controls")
    args = parser.parse_args(argv)

    sndev = _resolve_binary(args.sndev, "SENTINEL_SNDEV", "sndev")
    snlite = _resolve_binary(args.snlite, "SENTINEL_SNLITE", "snlite")
    root = args.root.resolve()
    manifest = yaml.safe_load((root / "manifest.yaml").read_text(encoding="utf-8"))
    flavours = manifest["flavours"]
    expected_slugs = list(flavours.keys())

    with tempfile.TemporaryDirectory(prefix="sre-check-install-") as td:
        work = Path(td)
        check_list_flavours(sndev, "server", root, work, expected_slugs)
        check_list_flavours(snlite, "companion", root, work, expected_slugs)

        # Server: all 4 flavours
        for slug, cfg in flavours.items():
            init_and_verify(sndev, "server", slug, cfg, root, work)

        # Companion: bare and companion (edition in {"both", "companion"})
        for slug, cfg in flavours.items():
            if cfg.get("edition") in ("both", "companion"):
                init_and_verify(snlite, "companion", slug, cfg, root, work)

        if args.controls:
            run_controls(sndev, snlite, root, manifest, work)

    print("\ncheck-install.py: ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
