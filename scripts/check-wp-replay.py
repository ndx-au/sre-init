#!/usr/bin/env python3
"""Exercise an installed Edge kit through the HTTP API in disposable projects."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import secrets
import shutil
import socket
import subprocess
from tempfile import TemporaryDirectory
from threading import Barrier, Thread
import time
from urllib.parse import parse_qs, urlparse
from urllib.request import Request, build_opener, ProxyHandler

ROOT = Path(__file__).resolve().parents[1]
HTTP = build_opener(ProxyHandler({}))

# This test-only flow is installed in the disposable kit, never shipped with it.
# Count actual INSERTs and UPDATEs independently of the replay's own counters.
OBSERVE = """
function setup() end
function cleanup() end
function failed(err) error(err) end
function main(params)
  require("md/repository")
  sn.md.wp_repo.bootstrap()
  sn.db.exec("CREATE TABLE IF NOT EXISTS writes (id INTEGER)")
  for _, tbl in ipairs({"wp_content", "wp_media"}) do
    for _, op in ipairs({"INSERT", "UPDATE"}) do
      sn.db.exec("CREATE TRIGGER IF NOT EXISTS count_" .. tbl .. op ..
        " AFTER " .. op .. " ON " .. tbl .. " BEGIN INSERT INTO writes VALUES (NEW.id); END")
    end
  end
  if params.interrupt then
    sn.db.exec([[
      CREATE TRIGGER interrupt BEFORE UPDATE ON wp_sync_checkpoint
      WHEN NEW.key = 'last_ack_seq' AND NEW.value = '2'
      BEGIN SELECT RAISE(ABORT, 'interrupted acknowledgement'); END
    ]])
  elseif params.recover then
    sn.db.exec("DROP TRIGGER IF EXISTS interrupt")
  end
  return {
    receipts = sn.db.query("SELECT seq FROM wp_processed_events ORDER BY seq"),
    writes = sn.db.query("SELECT id FROM writes ORDER BY rowid"),
    post = sn.md.wp_repo.get_content(1),
    media = sn.md.wp_repo.get_media(2),
    page = sn.md.wp_repo.get_content(3),
    receipt = sn.md.wp_repo.is_event_processed("2")
  }
end
"""


def event(seq, kind, entity, identity):
    return dict(seq=seq, event_id=seq, event_type=kind, entity_type=entity, entity_id=identity)


EVENTS = [event(1, "post_updated", "post", 1), event(2, "media_added", "attachment", 2),
          event(3, "post_updated", "page", 3)]


class Feed(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        url = urlparse(self.path)
        status = 200
        if url.path == "/snapshot":
            # The known-bad writer pauses all readers on the same stale snapshot.
            self.server.snapshot.wait(timeout=15)
            data = {}
        elif url.path == "/wp-json/sn-wp/v1/events":
            cursor = int(parse_qs(url.query)["since_seq"][0])
            if cursor == 3 and getattr(self.server, "overlap", None):
                # All workers have fetched the missing post and are looking for its deletion.
                self.server.overlap.wait(timeout=15)
            data = {"events": self.server.events, "has_more": False}
            if self.server.fault in ("missing", "unavailable"):
                pending = [e for e in self.server.events if e["seq"] > cursor]
                data = {"events": pending[:1], "has_more": len(pending) > 1,
                        "max_seq": self.server.events[-1]["seq"]}
            if self.server.fault == "page":
                if cursor == 0:
                    data = {"events": EVENTS[:1], "has_more": True}
                else:
                    status = 503
        elif url.path in ("/wp-json/wp/v2/posts/1", "/wp-json/wp/v2/media/2", "/wp-json/wp/v2/pages/3"):
            identity = int(url.path[-1])
            if self.server.fault == "entity" and identity == 2:
                status = 503
            if identity == 1 and self.server.fault in ("missing", "unavailable"):
                status = 404 if self.server.fault == "missing" else 503
            data = {"id": identity, "title": {"rendered": f"fixture-{identity}"}, "status": "publish"}
        else:
            data, status = {}, 404
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(data).encode())


def check(condition, message):
    if not condition:
        raise AssertionError(message)


@contextmanager
def harness(binary, project, env):
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        base = "http://127.0.0.1:%d" % sock.getsockname()[1]
    with subprocess.Popen([binary, "harness", "start", "-p", ".", "--port", base.split(":")[-1]],
                          env=env, cwd=project, stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT) as process:
        def api(path, payload=None):
            check(process.poll() is None, "harness exited")
            data = json.dumps(payload).encode() if payload is not None else None
            req = Request(base + path, data=data, headers={"Content-Type": "application/json"})
            with HTTP.open(req, timeout=20) as response:
                return json.load(response)

        def run(name, fail=False, **params):
            key = api(f"/fl/sn-wp-edge:{name}/run", params)["id"]
            for _ in range(200):
                result = api("/ex/" + key)
                if result["status"] in ("FAILED", "SUCCESS"):
                    check(result["status"] == ("FAILED" if fail else "SUCCESS"),
                          f"{name} expected {'failure' if fail else 'success'}, got {result['status']} {result.get('err')}")
                    return result.get("err") if fail else result["result"]
                time.sleep(0.05)
            raise TimeoutError(f"{name} status {result['status']}")

        try:
            for _ in range(100):
                try:
                    check(api("/api/config")["vault_initialized"], "vault unavailable")
                    break
                except OSError:
                    time.sleep(0.1)
            else:
                raise TimeoutError("harness did not become ready")
            yield api, run
        finally:
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=10)
                except subprocess.TimeoutExpired:
                    process.kill()


def substitute(path, old, new):
    text = path.read_text()
    check(text.count(old) == 1, f"fixture anchor missing in {path.name}")
    path.write_text(text.replace(old, new))


def deleted_update(feed, run):
    feed.events, feed.fault = EVENTS[:2], None
    check(run("reconcile")["last_seq"] == 2, "initial content missing")
    update = event(3, "post_updated", "post", 1)
    deletion = event(4, "post_deleted", "post", 1)
    for error, later in (("missing", []), ("missing", [dict(deletion, entity_type="page")]),
                         ("missing", [dict(deletion, entity_id=2)]),
                         ("missing", [dict(deletion, seq=5)]),
                         ("missing", [dict(deletion, event_type="post_trashed")]),
                         ("unavailable", [deletion])):
        feed.events, feed.fault = [update] + later, error
        check("entity fetch failed" in str(run("reconcile", fail=True)), "unexpected failure")
        health = run("sync_health")["sync"]
        check(health["last_ack_seq"] == 2 and health["failed_seq"] == 3, "unconfirmed update acknowledged")
    print("Unconfirmed 404, wrong type, wrong ID, gap, trash and 503 with deletion stopped at 3, cursor 2")
    return health


def overlapping_delete(feed, run):
    feed.events, feed.fault = EVENTS[:2], None
    check(run("reconcile")["last_seq"] == 2, "initial content missing")
    feed.events = [event(3, "post_updated", "post", 1), event(4, "post_deleted", "post", 1)]
    feed.fault = "missing"
    feed.overlap = Barrier(3, action=lambda: setattr(feed, "overlap", None))
    feed.snapshot = Barrier(3)
    try:
        with ThreadPoolExecutor(max_workers=3) as pool:
            executions = [pool.submit(run, "reconcile") for _ in range(3)]
            results = [worker.result() for worker in executions]
    finally:
        feed.overlap = None
    check(all(r["last_seq"] == 4 for r in results), "competing execution stalled")
    check(sum(r["processed"] for r in results) == 2, "unexpected processing count")
    health = run("sync_health")["sync"]
    check(health["last_ack_seq"] == 4 and health["failed_seq"] == health["retries"] == 0,
          "recovered cursor masks a competing failure")
    state = run("observe")
    check([r["seq"] for r in state["receipts"]] == [1, 2, 3, 4], "receipt gap")
    check(state["post"]["status"] == "deleted" and [r["id"] for r in state["writes"]] == [1, 2, 1],
          "incorrect effective writes in concurrent replay")
    print("Three overlapping executions succeeded, two events processed once, cursor 4, one delete")


def trial(binary, feed, fault, control=None):
    with TemporaryDirectory(prefix="edge-replay-") as tmp:
        project = Path(tmp)
        env = dict(PATH=os.environ["PATH"], HOME=tmp, TMPDIR=tmp,
                   SENTINEL_VAULT_PASSPHRASE=secrets.token_hex(32))
        subprocess.run([binary, "sre", "init", "-p", ".", "--with-local", ROOT, "--with-bundle", "wp-edge", "-n"],
                       env=env, cwd=tmp, check=True, stdout=subprocess.DEVNULL)
        kit = project / "sn.wp-edge"
        replay = kit / "fl/reconcile.lua"
        module = kit / "md/events.lua"
        for path in (replay, module):
            check(path.read_bytes() == (ROOT / "kits" / path.relative_to(project)).read_bytes(), "unexpected installed kit")
        # Manual API invocations only. Avoid a clock-driven run during the fault.
        substitute(replay, "if cron then", "if false then")
        (kit / "fl/observe.lua").write_text(OBSERVE)
        if control == "stale-read":
            substitute(module, 'sn.db.exec("UPDATE wp_processed_events SET seq = seq WHERE 0")', "")
            substitute(module, "if received(key, seq) then return end",
                       "if received(key, seq) then return end\n"
                       f'      if seq == 3 then sn.http.get("http://127.0.0.1:{feed.server_port}/snapshot") end')
        elif control == "skip":
            substitute(replay, 'repo.set_checkpoint("reconcile_failed_seq", tostring(cursor + 1))',
                       'repo.set_checkpoint("reconcile_failed_seq", tostring(cursor + 1))\n'
                       '    repo.set_checkpoint("last_ack_seq", tostring(cursor + 1))')
        elif control == "success":
            substitute(replay, 'error("page fetch failed")', "return")
        elif control == "duplicate":
            substitute(module, "return receipt ~= nil", "return false")
        elif control == "blind-404":
            substitute(module, "and deleted_later(client, event, id) then", "then")
        elif control == "stalled-404":
            substitute(module, "and deleted_later(client, event, id) then", "and false then")
        feed.events, feed.fault = EVENTS, fault
        with harness(binary, tmp, env) as (api, run):
            for name in ("wp_central_origin", "wp_central_username", "wp_central_app_password"):
                value = f"http://127.0.0.1:{feed.server_port}" if name == "wp_central_origin" else secrets.token_hex(8)
                check(api("/sc", {"name": name, "value": value}).get("ok"), "vault setup failed")
            run("observe", **({"interrupt": True} if fault == "interrupt" else {}))
            if fault == "overlap":
                return overlapping_delete(feed, run)
            if fault == "deleted":
                health = deleted_update(feed, run)
            else:
                health = check_failed(run, fault)
        if fault == "deleted":
            feed.fault = "missing"
            feed.events = [event(3, "post_updated", "post", 1), event(4, "post_deleted", "post", 1)]
            with harness(binary, tmp, env) as (_, run):
                check(run("sync_health")["sync"] == health, "restart lost failed state")
                check(run("reconcile")["last_seq"] == 4, "did not reach matching tombstone")
                first = run("observe")
                check(first["post"]["status"] == "deleted", "post not deleted")
                feed.events = [event(5, "post_updated", "post", 1),
                               event(6, "post_updated", "page", 3),
                               event(7, "post_deleted", "post", 1)]
                check(run("reconcile")["last_seq"] == 7, "did not reach second deletion")
                final = run("observe")
                check(final["page"]["title"] == "fixture-3", "unrelated page update lost")
                check([r["id"] for r in final["writes"]] == [1, 2, 1, 3, 1], "unexpected writes")
                print("Restart reached deleted post at 4 and replayed unrelated page before deletion at 7")
            return
        feed.fault = None
        with harness(binary, tmp, env) as (_, run):
            check(run("sync_health")["sync"] == health, "restart lost progress")
            run("observe", recover=True)
            for _ in range(2):
                check(run("reconcile")["last_seq"] == 3, "incorrect recovered cursor")
            health = run("sync_health")["sync"]
            check(health["last_ack_seq"] == 3 and health["failed_seq"] == health["retries"] == 0
                  and health["last_reconcile_success"] != "never", "recovery health")
            observed = run("observe")
            check([r["id"] for r in observed["writes"]] == [1, 2, 3], "incorrect effective writes")
            for index, key in enumerate(("post", "media", "page"), 1):
                check(observed[key]["title"] == f"fixture-{index}", "wrong content")
            feed.events = [event(4, "post_deleted", "post", 1), event(5, "media_deleted", "attachment", 2),
                           event(6, "unsupported", "page", 3)]
            check("unknown event type" in str(run("reconcile", fail=True)), "unrecognized event passed")
            observed = run("observe")
            check(observed["post"]["status"] == "deleted" and not observed.get("media"), "deletions lost")
            health = run("sync_health")["sync"]
            check(health["last_ack_seq"] == 5 and health["failed_seq"] == 6, "unsupported event acknowledged")
            print(f"{fault}: recovered to 3, one write each, deletes applied, unknown event blocked at 6")


def check_failed(run, fault):
    error = run("reconcile", fail=True)
    cause = {"entity": "entity fetch failed", "page": "page fetch failed",
             "interrupt": "interrupted acknowledgement"}[fault]
    check(cause in str(error), f"unexpected failure for {fault}: {error}")
    health = run("sync_health")["sync"]
    check(health["last_ack_seq"] == 1 and health["failed_seq"] == 2 and health["retries"] == 1
          and health["last_reconcile"] != "never" and health["last_reconcile_success"] == "never",
          f"wrong failed state: {health}")
    observed = run("observe")
    check(observed["receipt"] == (fault == "interrupt"), "wrong receipt before restart")
    print(f"{fault}: failure at 2, cursor 1, retries 1")
    return health


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sentinel", default="sentinel")
    parser.add_argument("--controls", action="store_true")
    args = parser.parse_args()
    binary = shutil.which(args.sentinel)
    if not binary:
        parser.error("Sentinel binary not found")
    with ThreadingHTTPServer(("127.0.0.1", 0), Feed) as feed:
        Thread(target=feed.serve_forever, daemon=True).start()
        for fault in ("overlap", "deleted", "entity", "page", "interrupt"):
            trial(binary, feed, fault)
        if args.controls:
            for fault, mutation, reason in (("overlap", "stale-read", "database is locked"),
                                             ("entity", "skip", "wrong failed state"),
                                             ("page", "success", "expected failure, got SUCCESS"),
                                             ("interrupt", "duplicate", "incorrect effective writes"),
                                             ("deleted", "blind-404", "expected failure, got SUCCESS"),
                                             ("deleted", "stalled-404", "expected success, got FAILED")):
                try:
                    trial(binary, feed, fault, mutation)
                except AssertionError as error:
                    if reason not in str(error):
                        raise
                    print(f"Rejected {mutation} control: {error}")
                else:
                    raise AssertionError(f"accepted {mutation} control")


if __name__ == "__main__":
    main()
