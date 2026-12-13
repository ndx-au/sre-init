"""Compare two local sn.core-agent revisions in disposable, customized SREs."""
import argparse
import hashlib
import os
import re
import shutil
import subprocess
import tempfile
from importlib.metadata import version
from pathlib import Path

if version("copier") != "9.19.1":
    raise SystemExit("Use Copier 9.19.1 for the signed trial adapter")

from copier._main import Worker

ROOT = Path(__file__).resolve().parents[1]
KIT = "sn.core-agent"
LUA = f"{KIT}/md/agent_memory.lua"
TWIN = LUA + ".md"
LOCAL = {LUA: b"-- local memory policy\n", TWIN: b"# Local memory policy\n"}
INCOMING = {LUA: b"-- upstream revision\n", TWIN: b"# Upstream revision\n"}
UNRELATED = "operator.bin"
IDENTITY = "NDX Agent <agents@ndx.video>"


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def git(cwd, *args):
    return subprocess.check_output(["git", *args], cwd=cwd)


def commit(cwd, message):
    git(cwd, "add", "-A")
    git(cwd, "commit", "-q", "-S", "--allow-empty", "-m", message)
    git(cwd, "verify-commit", "HEAD")
    identity = git(cwd, "log", "-1", "--format=%an <%ae>%n%cn <%ce>").decode()
    check(identity.splitlines() == [IDENTITY, IDENTITY], "unexpected identity")


class SignedWorker(Worker):
    """Copier 9.19.1 normally disables signing for its scratch commits."""

    def _git_commit(self, message="Render trial snapshot"):
        commit(Path.cwd(), message)


def files(folder):
    result = {}
    for item in folder.iterdir():
        if item.name == ".git":
            continue
        check(not item.is_symlink(), f"unexpected symlink {item}")
        if item.is_dir():
            for path, data in files(item).items():
                result[f"{item.name}/{path}"] = data
        else:
            result[item.name] = item.read_bytes()
    return result


def write(folder, snapshot):
    for path, content in snapshot.items():
        dest = folder / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(content)


def digest(snapshot):
    result = hashlib.sha256()
    for path, content in sorted(snapshot.items()):
        result.update(path.encode() + b"\0" + hashlib.sha256(content).digest())
    return result.hexdigest()


def export(ref):
    sha = git(ROOT, "rev-parse", "--verify", "--end-of-options", ref + "^{commit}").decode().strip()
    paths = git(ROOT, "ls-tree", "-rz", "--name-only", sha, f"kits/{KIT}/")
    result = {p[5:]: git(ROOT, "show", f"{sha}:{p}") for p in paths.decode().split("\0") if p}
    check(set(LOCAL) <= result.keys(), f"missing trial pair in {sha}")
    print(ref, sha, digest(result))
    return result


def template(folder, base, target):
    folder.mkdir()
    git(folder, "init", "-q")
    for tag, data in [("v1.0.0", base), ("v2.0.0", target)]:
        shutil.rmtree(folder / KIT, ignore_errors=True)
        write(folder, {**data, "copier.yml": b"_templates_suffix: .jinja\n",
                       ".copier-answers.yml.jinja": b"{{ _copier_answers | to_nice_yaml }}\n"})
        commit(folder, tag)
        git(folder, "tag", "-s", tag, "-m", "Local trial only")
        git(folder, "verify-tag", tag)


def payload(stage):
    result = files(stage)
    result.pop(".copier-answers.yml", None)
    return result


def native(stage, base, target, scratch):
    # An operator stages the target and three-way merges customized files.
    current = payload(stage)
    for path in sorted(base.keys() | target.keys()):
        if base.get(path) == target.get(path):
            continue
        if current.get(path) != base.get(path):
            write(scratch, {"local": current[path], "base": base[path], "new": target[path]})
            proc = subprocess.run(["git", "merge-file", "-p", "local", "base", "new"],
                                  cwd=scratch, stdout=subprocess.PIPE)
            check(proc.returncode in (0, 1), "unexpected merge result")
            write(stage, {path: proc.stdout})
        elif path in target:
            write(stage, {path: target[path]})
        else:
            (stage / path).unlink()


def copier(stage):
    with SignedWorker(dst_path=stage, defaults=True, overwrite=True,
                      vcs_ref="v2.0.0", conflict="inline", quiet=True) as worker:
        worker.run_update()


def changed(before, after):
    return {p for p in before.keys() | after.keys() if before.get(p) != after.get(p)}


def preview_check(before, after, proposal):
    check(changed(before, after) == proposal, "incomplete preview")


def preserve(actual, expected):
    check(actual[TWIN] == expected[TWIN], "customized twin lost")
    check(actual == expected, "unexpected upgraded tree")


def rollback_check(actual, original):
    check(digest(actual) == digest(original), "incomplete rollback")


def reject(function, reason, *args):
    try:
        function(*args)
    except ValueError as error:
        check(str(error) == reason, "wrong rejection")
        print("Rejected", reason)
        return
    raise ValueError(f"control escaped: {reason}")


def trial(folder, source, base, target, sentinel, method):
    stage = folder / "proposal"
    project = folder / "sre"
    project.mkdir(parents=True)
    env = dict(os.environ, HOME=str(folder), XDG_CACHE_HOME=str(folder / "cache"))

    def run(*args):
        return subprocess.check_output([sentinel, "sre", *args, "-p", "."],
                                       cwd=project, env=env, text=True)

    run("init", "--minimal", "-n")
    if method == "copier":
        with SignedWorker(src_path=str(source), dst_path=stage, defaults=True,
                          vcs_ref="v1.0.0", quiet=True) as worker:
            worker.run_copy()
        git(stage, "init", "-q")
    else:
        write(stage, base)
    check(payload(stage) == base, "initial rendering differs")
    edits = {p: prefix + base[p] for p, prefix in LOCAL.items()}
    write(stage, {**edits, UNRELATED: b"private local work\x00\xff\n"})
    original = payload(stage)
    write(project, original)
    if method == "copier":
        commit(stage, "Customized fixture")
        copier(stage)
    else:
        native(stage, base, target, folder)

    proposal = payload(stage)
    conflicts = {p for p, value in proposal.items() if b"<<<<<<<" in value}
    overlaps = {p for p in LOCAL if base[p] != target[p]}
    check(conflicts == overlaps, f"unexpected conflicts: {conflicts}")
    expected = {**target, UNRELATED: original[UNRELATED]}
    for p in LOCAL:
        expected[p] = LOCAL[p] + target[p]
    planned = changed(original, proposal)
    print(method, "preview", *sorted(planned), flush=True)
    if conflicts:
        print("Resolve overlaps by retaining local policy above incoming text", sorted(conflicts))
    write(stage, {p: expected[p] for p in conflicts})
    resolved = payload(stage)
    preview_check(original, resolved, planned)
    preserve(resolved, expected)
    if method == "copier":
        commit(stage, "Resolve policy conflicts")
        copier(stage)
    else:
        native(stage, target, target, folder)
    check(payload(stage) == resolved, "non-idempotent reapplication")

    # Only the scoped kit and unrelated operator file belong to this trial.
    def installed():
        return {**{f"{KIT}/{p}": v for p, v in files(project / KIT).items()},
                UNRELATED: (project / UNRELATED).read_bytes()}

    def apply(snapshot):
        for path in installed().keys() - snapshot.keys():
            (project / path).unlink()
        write(project, {p: snapshot[p] for p in changed(installed(), snapshot)})

    check(installed() == original, "project changed during preview")
    apply(resolved)
    preserve(installed(), expected)
    apply(payload(stage))
    preserve(installed(), expected)
    validation = run("validate")
    tests = run("test", KIT)
    check(re.search(r"Validated 1 kit\(s\) with 0 warning", validation), validation)
    check(re.search(r"Tests: [1-9]\d* passed, 0 failed, 0 skipped", tests), tests)
    print(validation.strip(), tests.strip().split("Tests:")[-1])
    preserve(installed(), expected)
    overwrite = sorted(planned & original.keys() & resolved.keys())
    if overwrite:
        reject(preview_check, "incomplete preview", original, installed(), planned - {overwrite[0]})
    broken = folder / "silent-overwrite"
    write(broken, installed())
    write(broken, {TWIN: target[TWIN]})
    reject(preserve, "customized twin lost", files(broken), expected)
    apply(original)
    rollback_check(installed(), original)
    missed = min(planned)
    incomplete = installed()
    if missed in resolved:
        incomplete[missed] = resolved[missed]
    else:
        del incomplete[missed]
    broken = folder / "partial-rollback"
    write(broken, incomplete)
    reject(rollback_check, "incomplete rollback", files(broken), original)
    print(method, "initial", digest(original), "updated", digest(resolved),
          "restored", digest(installed()))
    return original, resolved


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("old")
    parser.add_argument("new")
    parser.add_argument("--sentinel", default="sentinel")
    args = parser.parse_args()
    sentinel = shutil.which(args.sentinel)
    check(sentinel, "missing Sentinel executable")
    sentinel = str(Path(sentinel).absolute())
    for role in ("AUTHOR", "COMMITTER"):
        check(git(ROOT, "var", f"GIT_{role}_IDENT").decode().startswith(IDENTITY + " "),
              "NDX Agent shell required")
    base, target = export(args.old), export(args.new)
    check(base != target, "no upstream kit changes")
    for case in ("unmodified", "overlap"):
        print("Trial", case, flush=True)
        incoming = target.copy()
        if case == "overlap":
            for path, prefix in INCOMING.items():
                incoming[path] = prefix + target[path]
        with tempfile.TemporaryDirectory(prefix="upgrade-") as tmp:
            folder = Path(tmp)
            source = folder / "template"
            template(source, base, incoming)
            results = [trial(folder / m, source, base, incoming, sentinel, m)
                       for m in ("native", "copier")]
            check(results[0] == results[1], "methods differed")


if __name__ == "__main__":
    main()
