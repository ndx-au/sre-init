---
name: sre-companion
description: >
  Operating and authoring on NDX Sentinel Companion (snlite) using the Yin-Yang
  method, agent.* namespace, Control v2 durable proposals, operator C3 review,
  scoped clients, and lean native stdio MCP (snlite mcp). Activate for Companion
  or AI-harness integration work.
paths:
  - "sentinel.yaml"
  - "agent.*/**"
---

# Sentinel Companion (`snlite`) & Yin-Yang Workflow

## The Yin-Yang Method & Standalone Survival

- **Yin (AI harness):** Handles ambiguity, intent discovery, synthesis, and
  authoring/refactoring proposals.
- **Yang (Sentinel Companion `snlite`):** Executes repeatable logic
  deterministically in M7 Lua + SQLite + YAML with near-zero marginal token
  cost, durable receipts, and enforced `outbound.origins` / `sn.secret.ref`.
- **Standalone Survival Principle:** Every crystallized kit must be ordinary
  NDX Sentinel code (`fl/*.lua`, `lib/*.lua`, `test/*.yaml`) that runs natively
  on `snlite` or `snprod` after every AI harness is removed — never a wrapper
  around LLM callbacks.
- **Reuse before create:** Inspect existing kits and flows before scaffolding a
  new kit. Place personal crystallized kits in the `agent.<name>` namespace.

## Control v2 Durable Proposals (`/v2/proposals`)

Companion owns the authoritative policy boundary for authoring and execution:

- Flow execution uses `POST /v2/operations` with a mandatory `operation_id`.
- Authoring mutations (`source.create`, `source.write`, `kit.scaffold`,
  `kit.reload`, `flow.run`) use `/v2/proposals` with server-computed
  classification (`C1`/`C2`/`C3`), unified diff, declared effects
  (`outbound.origins`, `sn.secret.ref`), ETag/absent preconditions,
  edition-bound `intent_digest`, and expiry.
- Probe `/v2/capabilities` first (`proposal.durable`, `proposal.apply`,
  `approval.native_review`, `triggers.dynamic`, `outbound.http`,
  `outbound.secrets`) and fail closed if a capability is unavailable.
- On `unknown_outcome`, reconcile via `/v2/operations/{id}` or
  `/v2/executions/{id}` — never blindly repeat a mutation.

## Operator Trust Domain & C3 Review

Client principals and human operators are strictly separated to prevent
self-approval:

```bash
snlite operator init -p .                  # Set salted Argon2id operator passphrase
snlite review -p .                         # List pending C3 proposals in CLI
snlite review <id> --ui -p .               # Open zero-Node local Review UI on loopback
snlite approve <id> -p .                   # Approve single-use intent_digest-bound proposal
snlite deny <id> --reason "<text>" -p .    # Deny proposal with audit reason
snlite audit -p .                          # Inspect durable Companion audit trail
```

- Approval transitions `pending_review -> approved` and dispatches nothing
  (`Approval != Dispatch`).
- Operator credentials must never be stored in MCP configs, client env vars, or
  `.sentinel/clients.json`.

## Scoped Clients & Lean Native MCP (`snlite mcp`)

```bash
snlite client add <principal> --harness <name> -p .
snlite client list -p .
snlite client rotate <principal> -p .      # Preserves ownership of existing proposals
snlite client revoke <credential_id> -p .  # Takes effect immediately
snlite mcp -p .                            # Lean native stdio MCP talking to running snlite
```

- `snlite mcp` runs as a pure `stdio` MCP bridge to the running Companion over
  its private Unix socket or loopback endpoint, preserving single-process
  ownership of `.sentinel/control.db`.
- Local signed Git commits record crystallized kits into the ops-base; remote
  push, PR review, secret provisioning, and Server graduation remain human- and
  CI-governed.
