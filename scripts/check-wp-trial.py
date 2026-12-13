"""Check redacted operator observations. Fixture success cannot qualify a release."""

import argparse
import copy
import json
import sys
from pathlib import Path

STAGES = ("publish", "preview", "promote", "interrupt", "update", "delete", "recover")


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def preflight(config):
    require(config.get("vault_initialized") is True and config.get("ok", True) is True,
            "vault unavailable: initialize the harness vault before any external writes")


def marker(value):
    return isinstance(value, str) and bool(value.strip())


def check(report, source):
    require(report["source"] == source, "unexpected evidence source")
    negative = report["negative_preflight"]
    require(negative["vault_initialized"] is False and negative["blocked"] is True
            and type(negative["writes"]) is int and negative["writes"] == 0,
            "unverified vault-off refusal before writes")
    runs = report["runs"]
    require(isinstance(runs, list) and len(runs) == 2, "need two complete consecutive runs")
    ids = set()
    executions = set()
    previous = None
    for run in runs:
        preflight(run["central"])
        preflight(run["edge"])
        stages = run["observations"]
        require([s["stage"] for s in stages] == list(STAGES), "incomplete or unordered run")
        start = run["start_seq"]
        require(type(start) is int and start >= 0 and (previous is None or start == previous),
                "nonconsecutive run")
        publish, preview, promote, interrupt, update, delete, recover = stages
        published = publish["origin"]
        # State tuples are [visible content marker, media digest, template marker].
        for stage in stages:
            for state in (stage["origin"], stage["edge"]):
                require(isinstance(state, list) and len(state) == 3 and
                        (marker(state[0]) or state[0] is None) and marker(state[1]) and marker(state[2]),
                        "invalid observation")
            require(type(stage["seq"]) is int and type(stage["ack"]) is int, "missing cursor")
        require(marker(published[0]) and published[0] not in ids, "reused publication")
        ids.add(published[0])
        require(preview["origin"] == published and marker(preview["draft"])
                and preview["draft"] != published[0] and preview["seen"] == preview["draft"],
                "draft not previewed or draft exposed")
        promoted = promote["origin"]
        require(promoted[:2] == published[:2] and promoted[2] != published[2], "promotion missing")
        require(interrupt["origin"] == promoted and interrupt["delivery_paused"] is True,
                "interruption missing")
        require(update["origin"][1:] == promoted[1:] and marker(update["origin"][0])
                and update["origin"][0] != promoted[0], "update missing")
        require(delete["origin"] == [None, *promoted[1:]] and recover["origin"] == delete["origin"],
                "deletion missing")
        base = publish["seq"]
        require(base > start and all(s["seq"] == base for s in stages[:4])
                and base < update["seq"] < delete["seq"] == recover["seq"], "origin sequence mismatch")
        for stage in stages[:4]:
            require(stage["edge"] == stage["origin"] and stage["ack"] == base,
                    "visible state or cursor differs at " + stage["stage"])
        for stage in (update, delete):
            require(stage["edge"] == promoted and stage["ack"] == base, "unconfirmed delivery gap")
        require(recover["trigger"] == "cron" and marker(recover["execution"])
                and recover["ack"] == recover["seq"], "scheduled recovery missing")
        require(recover["execution"] not in executions, "reused recovery execution")
        executions.add(recover["execution"])
        require(recover["edge"] == recover["origin"], "stale state after deletion")
        effects = run["effective_sequences"]
        previous = recover["seq"]
        require(isinstance(effects, list) and all(type(n) is int for n in effects)
                and len(effects) == previous - start
                and all(n == start + i for i, n in enumerate(effects, 1)),
                "missing, duplicate or disordered effect")


def fixture():
    runs = []
    for i in (0, 4):
        item = [f"post-{i}", "image-hash", "v1"]
        promoted = [*item[:2], "v2"]
        deleted = [None, *promoted[1:]]
        states = [item, item, promoted, promoted, ["updated", *promoted[1:]], deleted, deleted]
        stages = []
        for j, state in enumerate(states):
            stages.append(dict(stage=STAGES[j], origin=state[:],
                               edge=(promoted if j in (4, 5) else state)[:],
                               seq=i + (2, 2, 2, 2, 3, 4, 4)[j], ack=i + (4 if j == 6 else 2)))
        stages[1].update(draft="private revision", seen="private revision")
        stages[3].update(delivery_paused=True)
        stages[6].update(trigger="cron", execution=f"example-{i}")
        runs.append(dict(start_seq=i, observations=stages, central=dict(vault_initialized=True),
                         edge=dict(vault_initialized=True), effective_sequences=list(range(i + 1, i + 5))))
    return dict(source="fixture", negative_preflight=dict(vault_initialized=False, blocked=True, writes=0),
                runs=runs)


def controls():
    data = fixture()
    check(data, "fixture")
    print("PASS fixture only")
    def retain_deleted(run):
        run["observations"][-1]["edge"][0] = "retained"

    cases = [
        ("vault unavailable", lambda r: r["edge"].update(vault_initialized=False)),
        ("scheduled recovery missing", lambda r: r["observations"][-1].update(ack=6)),
        ("stale state", retain_deleted),
        ("incomplete", lambda r: r["observations"].pop()),
        ("missing, duplicate", lambda r: r["effective_sequences"].append(8)),
        ("reused recovery", lambda r: r["observations"][-1].update(execution="example-0")),
        ("nonconsecutive run", lambda r: r.update(start_seq=3)),
        ("draft not previewed", lambda r: r["observations"][1].update(seen="post-4")),
    ]
    for reason, corrupt in cases:
        bad = copy.deepcopy(data)
        corrupt(bad["runs"][1])
        try:
            check(bad, "fixture")
        except ValueError as error:
            require(reason in str(error), "wrong rejection reason")
            print("REJECT", error)
        else:
            raise ValueError("accepted control: " + reason)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--preflight", action="store_true", help="read GET /api/config JSON from stdin")
    mode.add_argument("--example", action="store_true")
    mode.add_argument("--controls", action="store_true")
    mode.add_argument("--observations", type=Path)
    args = parser.parse_args()
    try:
        if args.preflight:
            preflight(json.load(sys.stdin))
            print("Vault ready")
        elif args.controls:
            controls()
        elif args.example:
            print(json.dumps(fixture(), indent=2))
        else:
            check(json.loads(args.observations.read_text()), "observed")
            print("Two runs consistent. Verify source records and prerequisite gates separately.")
    except (KeyError, TypeError, AttributeError, ValueError, OSError) as exc:
        sys.exit(f"REJECT: {exc}")
