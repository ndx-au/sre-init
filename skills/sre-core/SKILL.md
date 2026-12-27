---
name: sre-core
description: >
  Core M7/M8/M9 workflow for authoring, validating, testing, and operating a
  Sentinel Runtime Environment (SRE) on both Sentinel Server (sentinel) and
  Sentinel Companion (snlite). Activate for any general SRE task.
paths:
  - "**/*"
---

# Sentinel SRE — Core Workflow (M7/M8/M9)

A **Sentinel Runtime Environment (SRE)** is a Git-managed directory of kits,
flows, libraries, and tests served by a single NDX Sentinel harness. Both
**Sentinel Server** (`sentinel` / `snprod` / `sndev`) and **Sentinel Companion**
(`snlite` / `snlitedev`) execute the exact same M7 Lua runtime.

Product manual & operator runbooks: `https://docs.ndx-sentinel.com`.

## Standard Project Layout

```text
my-sre/
  sentinel.yaml            # Git-tracked SRE config (flavour, outbound.origins, exports.flows)
  shared/                  # Optional cross-kit Lua modules (require("shared.<name>"))
  <ns>.<name>/             # Kit directory matching kit.yaml namespace + name
    kit.yaml               # Kit manifest (namespace, name, version, dependencies)
    fl/<flow>.lua          # Flow handler: return function(ctx) ... end
    fl/<flow>.yaml         # Optional declarative trigger/input/limits/requires sidecar
    fl/<flow>.lua.md       # Required skill twin for agent context
    lib/<mod>.lua          # Kit-local Lua library (require("<mod>"))
    lib/<mod>.lua.md       # Required skill twin for agent context
    test/<suite>.yaml      # Declarative integration fixture (sre test)
    test/<unit>_test.lua   # Deterministic Lua unit test (sre test)
    ct/ pg/ tp/ fm/ pb/    # Optional File CMS content, pages, templates, forms, assets
  .sentinel/               # Machine-local runtime state (ALWAYS gitignored)
```

## Mandatory Validation & Test Loop

Run these commands from the SRE root (substitute `snlite` on Companion):

```bash
sentinel sre validate -p .   # Static catalog + sidecar validation (executes 0 Lua)
sentinel sre test -p .       # Deterministic test/*.yaml fixtures & test/*_test.lua units
sentinel harness reload -p . # Atomically publish a new compiled catalog generation
```

- `sre validate` compiles all Lua and validates all `fl/*.yaml` sidecars without
  executing a single Lua instruction.
- `sre test` runs in an isolated sandbox with fixed clock, mock HTTP, stub
  secrets, and disposable SQLite. Real network sockets and real vault secrets
  are always blocked during tests.
- Keep tests exclusively under `test/`. Never place `*_test.lua` under `fl/` or
  `lib/`.

## Skill Twin Discipline (`*.lua.md`)

Every non-test Lua file under `fl/` and `lib/` must have a non-empty adjacent
`*.lua.md` skill twin (for example, `fl/sync.lua` -> `fl/sync.lua.md`,
`lib/format.lua` -> `lib/format.lua.md`). Keep each twin concise: state the
file's purpose, inputs/outputs, invariants, and side effects so AI agents
understand the contract without guessing.

## Control v2 & C3 Human Approvals

- Runtime automation and inspection use the Control v2 HTTP API (`/v2/*`):
  `/v2/capabilities`, `/v2/operations`, `/v2/executions`, and `/v2/proposals`.
- Mutating operations carry a mandatory `operation_id` and an edition-bound
  `intent_digest`. On `unknown_outcome`, reconcile via `/v2/operations/{id}` or
  `/v2/executions/{id}` — never blindly retry a mutation.
- **C3 operations** (arbitrary source writes, unverified flow execution,
  production mutations) require explicit human approval through the operator
  trust domain (`snlite review --ui` / `snlite approve`). Approval never
  auto-dispatches (`Approval != Dispatch`).

## Vault & Secret Boundaries

- Never store credentials in Git-tracked files (`sentinel.yaml`, `fl/`, `lib/`,
  `test/`), environment dumps, or logs.
- Store runtime secrets in the machine-local vault (`sentinel sre secret set` on
  Server; `.sentinel/secrets.json` / vault on Companion).
- Flows reference secrets exclusively via opaque `sn.secret.ref("<name>")`
  handles; the host injects credentials only toward operator-allowlisted
  origins.
