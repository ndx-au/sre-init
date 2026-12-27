"""Static M7+ catalog validator and known-bad control suite for sre-init."""

from __future__ import annotations

import argparse
import re
import sys
import tempfile
from pathlib import Path
from typing import Iterable

import yaml

REPO_ROOT = Path(__file__).resolve().parents[1]

VALID_EDITIONS = {"companion", "server", "both"}
VALID_SIDECAR_KEYS = {"name", "description", "triggers", "input", "limits", "requires"}
SEMVER_RE = re.compile(r"^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$")
RETIRED_API_RULES = (
    ("ctx.secret", "retired-pre-m7-vault-api"),
    ("sentinel.emit", "retired-pre-m7-emit-api"),
    ("sn.cn.", "retired-pre-m7-cn-namespace"),
    ("sn.md.", "retired-pre-m7-md-namespace"),
)
MD_LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
DOC_LINK_FILES = ("README.md", "AGENTS.md", "AGENT-REFERENCE.md", "docs/README.md")


def _strip_lua_comments_and_blanks(text: str) -> list[str]:
    """Return non-blank, non-comment Lua lines (handling --[[ ... ]] blocks)."""
    # Remove block comments --[[ ... ]] (and --[=[ ... ]=])
    cleaned = re.sub(r"--\[(=*)\[.*?\]\1\]", "", text, flags=re.S)
    lines: list[str] = []
    for raw in cleaned.splitlines():
        line = re.sub(r"--.*$", "", raw).strip()
        if line:
            lines.append(line)
    return lines


def _check_flow_signature(lua_path: Path, rel: str, errors: list[str]) -> None:
    lines = _strip_lua_comments_and_blanks(lua_path.read_text(encoding="utf-8"))
    if not lines:
        errors.append(f"{rel}: empty flow; expected M7 'return function(ctx) ... end'")
        return
    has_return_fn = any(re.match(r"^return\s+function\s*\(", line) for line in lines)
    ends_with_end = re.search(r"\bend\s*$", lines[-1]) is not None
    if not (has_return_fn and ends_with_end):
        errors.append(
            f"{rel}: expected M7 flow signature 'return function(ctx) ... end'"
        )


def _check_retired_apis(root: Path, errors: list[str]) -> None:
    for base_name in ("kits", "flavours"):
        base = root / base_name
        if not base.is_dir():
            continue
        for lua_file in sorted(base.rglob("*.lua")):
            text = lua_file.read_text(encoding="utf-8")
            rel = str(lua_file.relative_to(root))
            for marker, rule_id in RETIRED_API_RULES:
                if marker in text:
                    errors.append(f"{rel}: retired pre-M7 API ({rule_id}) found")


def _check_yaml_files(root: Path, errors: list[str]) -> None:
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.suffix not in (".yaml", ".yml"):
            continue
        if ".git" in path.parts:
            continue
        try:
            with path.open(encoding="utf-8") as stream:
                list(yaml.safe_load_all(stream))
        except Exception as exc:
            errors.append(f"{path.relative_to(root)}: invalid YAML ({exc})")


def _check_markdown_links(root: Path, errors: list[str]) -> None:
    for rel_doc in DOC_LINK_FILES:
        doc = root / rel_doc
        if not doc.is_file():
            continue
        text = doc.read_text(encoding="utf-8")
        # Strip fenced code blocks so example snippets are not treated as links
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
                errors.append(f"{rel_doc}: broken relative link '{target}'")


def validate_root(root: Path, require_flavours: bool = False) -> list[str]:
    errors: list[str] = []
    manifest_path = root / "manifest.yaml"
    if not manifest_path.is_file():
        return ["manifest.yaml: file not found"]

    try:
        manifest = yaml.safe_load(manifest_path.read_text(encoding="utf-8"))
    except Exception as exc:
        return [f"manifest.yaml: invalid YAML ({exc})"]

    if not isinstance(manifest, dict):
        return ["manifest.yaml: root must be a YAML mapping"]

    if manifest.get("schema_version") != 2:
        errors.append(
            f"manifest.yaml: schema_version must be 2 (got {manifest.get('schema_version')!r})"
        )

    version = manifest.get("version")
    if not isinstance(version, str) or not SEMVER_RE.match(version):
        errors.append(f"manifest.yaml: version must be a semver string (got {version!r})")

    req_harness = manifest.get("requires_harness")
    if not isinstance(req_harness, str) or not req_harness.strip():
        errors.append("manifest.yaml: requires_harness must be a non-empty string")

    flavours = manifest.get("flavours")
    if not isinstance(flavours, dict):
        errors.append("manifest.yaml: flavours must be a mapping")
        flavours = {}
    elif require_flavours and not flavours:
        errors.append("manifest.yaml: flavours must be non-empty (--require-flavours)")

    referenced_kits: set[str] = set()
    for slug, cfg in flavours.items():
        if not isinstance(cfg, dict):
            errors.append(f"manifest.yaml: flavour '{slug}' must be a mapping")
            continue
        edition = cfg.get("edition")
        if edition not in VALID_EDITIONS:
            errors.append(
                f"manifest.yaml: flavour '{slug}' has invalid edition {edition!r} "
                f"(expected one of {sorted(VALID_EDITIONS)})"
            )
        desc = cfg.get("description")
        if not isinstance(desc, str) or not desc.strip():
            errors.append(f"manifest.yaml: flavour '{slug}' missing non-empty description")

        rel_path = cfg.get("path")
        if not isinstance(rel_path, str) or not rel_path.strip():
            errors.append(f"manifest.yaml: flavour '{slug}' missing path")
        else:
            flavour_dir = root / rel_path
            if not flavour_dir.is_dir():
                errors.append(f"manifest.yaml: flavour '{slug}' path '{rel_path}' does not exist")
            else:
                for req_file in ("sentinel.yaml", "README.md"):
                    if not (flavour_dir / req_file).is_file():
                        errors.append(
                            f"manifest.yaml: flavour '{slug}' missing {rel_path}/{req_file}"
                        )

        kits_list = cfg.get("kits", [])
        if not isinstance(kits_list, list):
            errors.append(f"manifest.yaml: flavour '{slug}' kits must be a list")
        else:
            for kit_name in kits_list:
                referenced_kits.add(kit_name)
                if not (root / "kits" / kit_name).is_dir():
                    errors.append(
                        f"manifest.yaml: flavour '{slug}' references unknown kit '{kit_name}'"
                    )

        skills_list = cfg.get("skills", [])
        if not isinstance(skills_list, list):
            errors.append(f"manifest.yaml: flavour '{slug}' skills must be a list")
        else:
            for skill_name in skills_list:
                if not (root / "skills" / skill_name / "SKILL.md").is_file():
                    errors.append(
                        f"manifest.yaml: flavour '{slug}' references unknown skill '{skill_name}'"
                    )

    unbundled = set(manifest.get("unbundled_kits") or [])
    kits_dir = root / "kits"
    if kits_dir.is_dir():
        disk_kits = sorted(p for p in kits_dir.iterdir() if p.is_dir())
        for kit_path in disk_kits:
            kit_name = kit_path.name
            if flavours and kit_name not in referenced_kits and kit_name not in unbundled:
                errors.append(
                    f"kits/{kit_name}: kit on disk is not referenced by any flavour or unbundled_kits"
                )
            _validate_kit(root, kit_path, errors)

    _check_retired_apis(root, errors)
    _check_yaml_files(root, errors)
    _check_markdown_links(root, errors)
    return errors


def _validate_kit(root: Path, kit_path: Path, errors: list[str]) -> None:
    kit_dir_name = kit_path.name
    kit_rel = str(kit_path.relative_to(root))

    # 1. kit.yaml
    kit_yaml_path = kit_path / "kit.yaml"
    if not kit_yaml_path.is_file():
        errors.append(f"{kit_rel}: missing kit.yaml")
    else:
        try:
            data = yaml.safe_load(kit_yaml_path.read_text(encoding="utf-8")) or {}
        except Exception as exc:
            errors.append(f"{kit_rel}/kit.yaml: invalid YAML ({exc})")
            data = {}
        if isinstance(data, dict):
            if "events" in data:
                errors.append(
                    f"{kit_rel}/kit.yaml: legacy 'events:' is retired; declare triggers in fl/*.yaml"
                )
            ns = data.get("namespace")
            name = data.get("name") or data.get("kit-name")
            if not ns or not name:
                errors.append(f"{kit_rel}/kit.yaml: must declare 'namespace' and 'name'")
            else:
                expected = f"{ns}.{name}" if "." not in str(name) else str(name)
                if expected != kit_dir_name:
                    errors.append(
                        f"{kit_rel}/kit.yaml: identity '{expected}' does not match directory '{kit_dir_name}'"
                    )

    # 2. Legacy md/ or cn/ directories
    for legacy_dir in ("md", "cn"):
        if (kit_path / legacy_dir).exists():
            errors.append(
                f"{kit_rel}/{legacy_dir}: legacy directory is retired; use lib/ or shared/"
            )

    # 3. fl/ flows, sidecars, twins, and misplaced tests
    fl_dir = kit_path / "fl"
    if fl_dir.is_dir():
        for lua_file in sorted(fl_dir.glob("*.lua")):
            rel = str(lua_file.relative_to(root))
            if lua_file.name.endswith("_test.lua"):
                errors.append(f"{rel}: test file must live under test/, not fl/")
                continue
            _check_flow_signature(lua_file, rel, errors)
            twin = lua_file.with_suffix(".lua.md")
            if not twin.is_file() or not twin.read_text(encoding="utf-8").strip():
                errors.append(f"{rel}: missing or empty skill twin '{twin.name}'")

        for sidecar in sorted(fl_dir.glob("*.yaml")):
            rel = str(sidecar.relative_to(root))
            matching_lua = sidecar.with_suffix(".lua")
            if not matching_lua.is_file():
                errors.append(f"{rel}: sidecar has no matching '{matching_lua.name}'")
            try:
                sc_data = yaml.safe_load(sidecar.read_text(encoding="utf-8")) or {}
            except Exception as exc:
                errors.append(f"{rel}: invalid sidecar YAML ({exc})")
                continue
            if not isinstance(sc_data, dict):
                errors.append(f"{rel}: sidecar must be a YAML mapping")
            else:
                unknown = set(sc_data.keys()) - VALID_SIDECAR_KEYS
                if unknown:
                    errors.append(f"{rel}: unknown sidecar keys {sorted(unknown)}")

    # 4. lib/ twins and misplaced tests
    lib_dir = kit_path / "lib"
    if lib_dir.is_dir():
        for lua_file in sorted(lib_dir.glob("*.lua")):
            rel = str(lua_file.relative_to(root))
            if lua_file.name.endswith("_test.lua"):
                errors.append(f"{rel}: test file must live under test/, not lib/")
                continue
            twin = lua_file.with_suffix(".lua.md")
            if not twin.is_file() or not twin.read_text(encoding="utf-8").strip():
                errors.append(f"{rel}: missing or empty skill twin '{twin.name}'")

    # 5. test/ suite presence
    test_dir = kit_path / "test"
    test_files = (
        list(test_dir.glob("*.yaml")) + list(test_dir.glob("*_test.lua"))
        if test_dir.is_dir()
        else []
    )
    if not test_files:
        errors.append(f"{kit_rel}: missing test/ suite (expected test/*.yaml or test/*_test.lua)")


def _write_valid_fixture(root: Path) -> None:
    (root / "manifest.yaml").write_text(
        yaml.safe_dump(
            {
                "schema_version": 2,
                "version": "2.0.0",
                "requires_harness": ">=0.6.0",
                "flavours": {
                    "companion": {
                        "edition": "companion",
                        "description": "Synthetic M7 companion flavour",
                        "path": "flavours/companion",
                        "kits": ["agent.starter"],
                        "skills": ["sre-core"],
                    }
                },
            },
            sort_keys=False,
        ),
        encoding="utf-8",
    )
    flavour_dir = root / "flavours" / "companion"
    flavour_dir.mkdir(parents=True)
    (flavour_dir / "sentinel.yaml").write_text("name: companion\nversion: 0.1.0\n", encoding="utf-8")
    (flavour_dir / "README.md").write_text("# Companion\n", encoding="utf-8")

    skill_dir = root / "skills" / "sre-core"
    skill_dir.mkdir(parents=True)
    (skill_dir / "SKILL.md").write_text("---\nname: sre-core\n---\n# Core\n", encoding="utf-8")

    kit_dir = root / "kits" / "agent.starter"
    for sub in ("fl", "lib", "test"):
        (kit_dir / sub).mkdir(parents=True)
    (kit_dir / "kit.yaml").write_text(
        "namespace: agent\nname: starter\nversion: 0.1.0\ndescription: Starter kit\n",
        encoding="utf-8",
    )
    (kit_dir / "fl" / "hello.lua").write_text(
        "return function(ctx)\n  return { ok = true, msg = 'hello' }\nend\n",
        encoding="utf-8",
    )
    (kit_dir / "fl" / "hello.lua.md").write_text("# hello flow\n", encoding="utf-8")
    (kit_dir / "fl" / "hello.yaml").write_text(
        "name: hello\ndescription: Greeting flow\n", encoding="utf-8"
    )
    (kit_dir / "lib" / "util.lua").write_text(
        "local M = {}\nfunction M.ping() return 'pong' end\nreturn M\n", encoding="utf-8"
    )
    (kit_dir / "lib" / "util.lua.md").write_text("# util library\n", encoding="utf-8")
    (kit_dir / "test" / "hello.yaml").write_text("flow: hello\nexpect:\n  ok: true\n", encoding="utf-8")


def _assert_control_fails(name: str, errors: list[str], expected_substrings: Iterable[str]) -> None:
    if not errors:
        raise AssertionError(f"Control '{name}' unexpectedly passed!")
    joined = "\n".join(errors)
    for needle in expected_substrings:
        if needle not in joined:
            raise AssertionError(
                f"Control '{name}' failed without expected diagnostic {needle!r}. Got:\n{joined}"
            )
    print(f"Control PASS [{name}]: rejected with -> {errors[0]}")


def run_controls() -> None:
    # 0. Valid synthetic M7 multi-flavour fixture
    with tempfile.TemporaryDirectory(prefix="catalog-valid-") as td:
        root = Path(td)
        _write_valid_fixture(root)
        errs = validate_root(root, require_flavours=True)
        if errs:
            raise AssertionError(f"Valid synthetic fixture failed:\n" + "\n".join(errs))
        print("Control PASS [valid-synthetic-m7]: passed with 0 errors")

    # 1. fl/*.lua not returning function(ctx)
    with tempfile.TemporaryDirectory(prefix="catalog-ctrl1-") as td:
        root = Path(td)
        _write_valid_fixture(root)
        (root / "kits/agent.starter/fl/hello.lua").write_text(
            "function main(ctx)\n  return { ok = true }\nend\n", encoding="utf-8"
        )
        _assert_control_fails("1-bad-flow-signature", validate_root(root, True), ["return function(ctx)"])

    # 2. Legacy md/ or cn/ directory
    with tempfile.TemporaryDirectory(prefix="catalog-ctrl2-") as td:
        root = Path(td)
        _write_valid_fixture(root)
        (root / "kits/agent.starter/md").mkdir()
        _assert_control_fails("2-legacy-md-dir", validate_root(root, True), ["legacy directory is retired"])

    # 3. kit.yaml containing legacy events:
    with tempfile.TemporaryDirectory(prefix="catalog-ctrl3-") as td:
        root = Path(td)
        _write_valid_fixture(root)
        (root / "kits/agent.starter/kit.yaml").write_text(
            "namespace: agent\nname: starter\nevents:\n  - on_boot\n", encoding="utf-8"
        )
        _assert_control_fails("3-kit-yaml-events", validate_root(root, True), ["legacy 'events:' is retired"])

    # 4. Retired API call (ctx.secret) in Lua source
    with tempfile.TemporaryDirectory(prefix="catalog-ctrl4-") as td:
        root = Path(td)
        _write_valid_fixture(root)
        (root / "kits/agent.starter/fl/hello.lua").write_text(
            "return function(ctx)\n  local k = ctx.secret('tok')\n  return { ok = k ~= nil }\nend\n",
            encoding="utf-8",
        )
        _assert_control_fails(
            "4-retired-api-vault",
            validate_root(root, True),
            ["retired pre-M7 API (retired-pre-m7-vault-api)"],
        )

    # 5. Missing .lua.md twin AND missing test/ suite
    with tempfile.TemporaryDirectory(prefix="catalog-ctrl5-") as td:
        root = Path(td)
        _write_valid_fixture(root)
        (root / "kits/agent.starter/fl/hello.lua.md").unlink()
        (root / "kits/agent.starter/test/hello.yaml").unlink()
        _assert_control_fails(
            "5-missing-twin-and-test",
            validate_root(root, True),
            ["missing or empty skill twin", "missing test/ suite"],
        )

    # 6. Invalid flavour edition AND unknown kit/skill reference in manifest.yaml
    with tempfile.TemporaryDirectory(prefix="catalog-ctrl6-") as td:
        root = Path(td)
        _write_valid_fixture(root)
        (root / "manifest.yaml").write_text(
            yaml.safe_dump(
                {
                    "schema_version": 2,
                    "version": "2.0.0",
                    "requires_harness": ">=0.6.0",
                    "flavours": {
                        "companion": {
                            "edition": "desktop-invalid",
                            "description": "Broken edition",
                            "path": "flavours/companion",
                            "kits": ["agent.missing"],
                            "skills": ["sre-missing"],
                        }
                    },
                },
                sort_keys=False,
            ),
            encoding="utf-8",
        )
        _assert_control_fails(
            "6-invalid-edition-and-refs",
            validate_root(root, True),
            ["invalid edition", "unknown kit 'agent.missing'", "unknown skill 'sre-missing'"],
        )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Validate sre-init M7+ catalog.")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="Repository root to validate")
    parser.add_argument(
        "--require-flavours",
        action="store_true",
        help="Require manifest.yaml flavours map to be non-empty",
    )
    parser.add_argument(
        "--controls",
        action="store_true",
        help="Run synthetic passing fixture and all 6 known-bad controls in TMPDIR",
    )
    args = parser.parse_args(argv)

    errors = validate_root(args.root.resolve(), require_flavours=args.require_flavours)
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1
    print(f"Catalog OK ({args.root.resolve()}): manifest.yaml v2, YAML, M7 invariants, and links verified")

    if args.controls:
        run_controls()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
