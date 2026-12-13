# Getting started

This guide takes you from zero to a running Sentinel instance with an executed flow. You need the **Sentinel harness binary** (from your distribution channel) and **Git** on your PATH.

---

## Prerequisites

| Required | Not required |
|----------|----------------|
| Git (version control, hot-reload, dashboard git panel) | Docker (optional; enables managed Postgres, RAG, compose stacks) |
| Sentinel harness binary | External database server (SQLite is embedded) |
| | Message broker, Redis, Kubernetes |

**Platforms:** Linux (recommended for production), macOS (development), Windows (`sentinel.exe` in examples below).

---

## 1. Verify the harness

```bash
sentinel version
```

You should see a version string. If the command is not found, add the binary to your `PATH` or use the full path to `sentinel`.

---

## 2. Initialize a project

```bash
mkdir my-project && cd my-project && git init
sentinel sre init
```

**Minimal init** creates:

- **Repo root:** `CLAUDE.md`, `.gitignore`, `.gitattributes`, `.claude/skills/` (when bundles install skills)
- **SRE root** (default `.`): `sentinel.yaml`, `.sentinel/config.json`, operator `README.md`

**No kits are installed by default.** Add starter content from this repository:

```bash
sentinel sre init --with-bundle core
# or after init:
sentinel sre bundle install core
```

**Offline / air-gapped**

Start in a fresh directory with `SRE_INIT` set to the absolute path of the checkout. The command below installs five core kits. Substitute `examples` for the five example kits. Omit `--with-bundle core` for a bare scaffold with zero kits. All three can pass validation, so check the actual names against [Kits and bundles](kits-and-bundles.md). Some releases omit the manual and manifest linked in the generated README.

```bash
sentinel sre init -p . --with-local "$SRE_INIT" --with-bundle core -n
if [ ! -e docs ] && [ ! -L docs ]; then cp -R "$SRE_INIT/docs" .; fi
if [ ! -e manifest.yaml ] && [ ! -L manifest.yaml ]; then cp "$SRE_INIT/manifest.yaml" .; fi
sentinel sre validate -p .
```

**Multiple SREs in one git repo:**

```bash
sentinel sre init -p central --wp-central
sentinel sre init -p edge --wp-edge
```

Repo-level files (`CLAUDE.md`, `.gitignore`) are written once; each `-p` path gets its own `sentinel.yaml` and kits.

---

## 3. Start the harness

```bash
sentinel harness start -p .
```

At startup the harness:

1. Reads `sentinel.yaml` and `.sentinel/config.json`
2. Discovers kits (`{namespace}.{name}/` with `kit.yaml`)
3. Loads flows from `fl/`, registers triggers, starts the API (default port **8080**)

Verify:

```bash
curl http://localhost:8080/hl
```

---

## 4. Start the dashboard (optional)

In a second terminal:

```bash
sentinel dashboard start
```

Open **http://localhost:9090**. The dashboard proxies the harness API and provides flows, executions, logs, kits, secrets, storage, backups, and RAG setup.

Everything in the dashboard can also be done via CLI or REST API.

---

## 5. Create and run a flow

Create `sn.core-agent/fl/hello.lua` (adjust kit name if you used a different bundle):

```lua
function main(params)
  local name = (params and params.name) or "World"
  ctx.log("info", "Hello, " .. name)
  return { message = "Hello, " .. name .. "!", at = sn.time.now() }
end
```

Run it:

```bash
curl -X POST http://localhost:8080/fl/sn-core-agent:hello/run \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice"}'
```

The response includes an execution id. View logs:

```bash
curl http://localhost:8080/ex/<execution-id>/lg
```

If hot-reload is enabled in `sentinel.yaml`, new files may be picked up without restart.

---

## 6. Next steps

| Topic | Guide |
|-------|--------|
| Concepts (SRE, kit, flow, trigger) | [Core concepts](concepts.md) |
| File layout | [Project layout](project-layout.md) |
| Ports, TLS, vault | [Configuration](configuration.md) |
| Starter kits | [Kits and bundles](kits-and-bundles.md) |
| Lua and triggers | [Writing flows](writing-flows.md) |
| Problems | [Troubleshooting](troubleshooting.md) |
