"""Verify the source catalog without running a harness."""

from pathlib import Path
import re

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


def check_source():
    manifest = yaml.safe_load((ROOT / "manifest.yaml").read_text())
    catalog(manifest)
    for file in ROOT.rglob("*"):
        if file.suffix in (".yaml", ".yml") and file.is_file():
            with file.open() as stream:
                list(yaml.safe_load_all(stream))
    for lua in (ROOT / "kits").rglob("*.lua"):
        if lua.name.endswith("_test.lua"):
            continue
        twin = lua.with_suffix(".lua.md")
        if not twin.is_file() or not twin.read_text().strip():
            raise ValueError(f"missing or empty companion: {twin.relative_to(ROOT)}")
    print("YAML and production Lua companions OK")
    return manifest


if __name__ == "__main__":
    check_source()
