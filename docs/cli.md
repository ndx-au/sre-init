# CLI reference

The `sentinel` binary is both the **harness** and the **management CLI**. Always pass `-p` with your SRE path in scripts (absolute paths recommended).

Global flags (all commands):

| Flag | Description |
|------|-------------|
| `-p`, `--project` | SRE directory (default: `.`) |
| `--debug` | Verbose harness logging |
| `--json` | Machine-readable output |
| `--no-input` | Fail instead of prompting (CI) |
| `--host` | Remote harness URL |
| `--token` | API bearer token |

---

## Project lifecycle

```bash
# Initialize (minimal — no kits)
sentinel sre init

# With starter bundle from sre-init
sentinel sre init --with-bundle core
sentinel sre init --with-local /path/to/sre-init --with-bundle core

# WordPress profiles (suppress default kits + wizard)
sentinel sre init -p central --wp-central
sentinel sre init -p edge --wp-edge

# Non-interactive
sentinel sre init --no-input --minimal

# Validate kits (manifest, README matrix, twins, tests)
sentinel sre validate
sentinel sre validate sn.core-agent
```

---

## Harness and dashboard

```bash
sentinel harness start -p .
sentinel harness start -p . --daemon
sentinel harness start -p ./central --compose-up wp-central --wp-port 8800

sentinel dashboard start
sentinel dashboard start localhost:8080
```

---

## Bundles and kits

```bash
sentinel sre bundle install core
sentinel sre bundle install core,examples
sentinel sre bundle list
sentinel sre bundle status

sentinel sre kit list
sentinel sre kit new acme.billing --desc "Billing workflows"
```

Bundles are defined in [sre-init manifest.yaml](../manifest.yaml). Install resolves from the Sentinel Kit Marketplace (SKM) when configured, with fallback to local sre-init content.

---

## Scaffolding

```bash
sentinel sre flow new assistant --kit sn.my-kit --preset agent
sentinel sre connector new lookup --kit sn.my-kit --preset tool
sentinel sre module new knowledge --kit sn.my-kit --preset rag
```

---

## Flow execution

```bash
# Run a flow (local harness)
sentinel run sn-core-agent:hello -p .

# With JSON params
sentinel run sn-core-agent:hello -p . --json '{"name":"Alice"}'
```

Equivalent HTTP: `POST /fl/sn-core-agent:hello/run`.

---

## Secrets

```bash
sentinel secret set api_key "sk-..."
sentinel secret list
```

Requires vault passphrase in environment when encryption is enabled.

---

## Version

```bash
sentinel version
```

---

## Common workflows

| Goal | Commands |
|------|----------|
| New automation project | `git init` → `sentinel sre init --with-bundle core` → `harness start` |
| Add examples later | `sentinel sre bundle install examples` |
| Check kit health | `sentinel sre validate` |
| Debug failed flow | `curl /ex?s=failed` → `curl /ex/{id}/lg` |

See [Operations](operations.md) and [Troubleshooting](troubleshooting.md).
