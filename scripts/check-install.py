"""Exercise README local installs with Sentinel, Python 3 and PyYAML."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

import yaml

ROOT = Path(__file__).resolve().parents[1]


def catalog(manifest):
    bundles = {name: item["kits"] for name, item in manifest["bundles"].items()}
    bundled = [kit for kits in bundles.values() for kit in kits]
    manual = manifest["unbundled_kits"]
    entries = bundled + manual
    if len(set(entries)) != len(entries):
        raise ValueError("duplicate manifest kit")
    disk = {p.name for p in (ROOT / "kits").iterdir() if p.is_dir()}
    if set(entries) != disk or (len(bundled), len(manual)) != (13, 5):
        raise ValueError(f"unexpected catalog counts or names: {set(entries) ^ disk}")
    for name in entries:
        if yaml.safe_load((ROOT / "kits" / name / "kit.yaml").read_text())["name"] != name:
            raise ValueError(f"incorrect kit identity: {name}")
    readme = (ROOT / "README.md").read_text()
    for profile in ("core", "examples"):
        row = re.search(rf"^\| `{profile}` \| ([^|]+) \|$", readme, re.M)
        if not row or len(bundles[profile]) != 5 or sorted(row[1].split(", ")) != sorted(bundles[profile]):
            raise ValueError(f"README and manifest disagree for {profile}")
    print("Catalog: 13 bundled + 5 manual, all 18 directories matched")
    return bundles


def missing_links(root):
    missing = set()
    pages = [root / name for name in ("README.md", "CLAUDE.md", "AGENTS.md")]
    pages.extend((root / "docs").glob("*.md"))
    for page in pages:
        for link in re.findall(r"\]\(([^ )]+)", page.read_text()):
            path = link.split("#")[0]
            if path and ":" not in path and not (page.parent / path).exists():
                missing.add(link)
    return sorted(missing)


def guidance(root, profile):
    missing = missing_links(root)
    if missing:
        raise ValueError(f"broken reference: {missing}")
    if profile != "bare":
        expected = {p.name for p in (ROOT / "skills").iterdir() if p.is_dir()}
        installed = root / ".claude/skills"
        for name in expected | {"sre-core", "sre-lua"}:
            if not (installed / name / "SKILL.md").is_file():
                raise ValueError(f"missing skill: {name}")


def check(binary, project, env, expected, profile):
    result = subprocess.run([binary, "sre", "validate", "-p", "."], cwd=project,
                            env=env, check=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True)
    actual = {file.parent.name for file in project.glob("*/kit.yaml")}
    if actual != set(expected):
        raise ValueError(f"kit mismatch: expected {sorted(expected)}, got {sorted(actual)}")
    if f"Validated {len(expected)} kit(s) with 0 warning(s)" not in result.stdout.splitlines():
        raise ValueError(f"validation did not confirm a clean install: {result.stdout}")
    guidance(project, profile)
    print(f"{profile}: {sorted(actual)}, validation clean, guidance OK")


def install(binary, work, selector):
    project = work / "project"
    home = work / "home"
    project.mkdir(parents=True)
    home.mkdir()
    env = {"HOME": str(home), "PATH": os.environ["PATH"], "TMPDIR": str(work)}
    args = ["--with-bundle", selector] if selector != "bare" else []
    command = ["sre", "init", "-p", ".", "--with-local", str(ROOT), *args, "-n"]
    documented = "sentinel " + " ".join(command).replace(str(ROOT), '"$SRE_INIT"')
    if documented not in (ROOT / "README.md").read_text().splitlines():
        raise ValueError(f"command absent from README: {documented}")
    subprocess.run([binary, *command], cwd=project, env=env, check=True)
    missing = missing_links(project)
    if missing:
        print(f"{selector}: raw scaffold unresolved links: {missing}")
    for name in ("docs", "manifest.yaml"):
        dest = project / name
        if not dest.exists() and not dest.is_symlink():
            copy = shutil.copytree if name == "docs" else shutil.copyfile
            copy(ROOT / name, dest)
    return project, env


def reject(reason, function, *args):
    try:
        function(*args)
    except ValueError as exc:
        if reason not in str(exc):
            raise
        print(f"Control rejected: {exc}")
        return
    raise ValueError(f"control escaped: {reason}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sentinel", default="sentinel")
    parser.add_argument("--controls", action="store_true")
    args = parser.parse_args()
    binary = str(Path(shutil.which(args.sentinel) or args.sentinel).resolve())
    manifest = yaml.safe_load((ROOT / "manifest.yaml").read_text())
    bundles = catalog(manifest)
    broken = missing_links(ROOT)
    if broken:
        raise ValueError(f"source references missing: {broken}")
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        for profile in ("bare", "core", "examples"):
            project, env = install(binary, work / profile, profile)
            check(binary, project, env, bundles.get(profile, []), profile)
        if not args.controls:
            return
        project, env = install(binary, work / "omitted", "bare")
        reject("kit mismatch", check, binary, project, env, bundles["core"], "core")
        project, env = install(binary, work / "swap", "core")
        shutil.rmtree(project / "sn.telemetry")
        shutil.copytree(ROOT / "kits/sn.eg-support", project / "sn.eg-support")
        reject("kit mismatch", check, binary, project, env, bundles["core"], "core")
        project, env = install(binary, work / "link", "core")
        with (project / "README.md").open("a") as readme:
            readme.write("\n[Missing](docs/missing-control.md)\n")
        reject("docs/missing-control.md", check, binary, project, env, bundles["core"], "core")
        manifest["unbundled_kits"][0] = bundles["core"][0]
        reject("duplicate manifest kit", catalog, manifest)


if __name__ == "__main__":
    main()
