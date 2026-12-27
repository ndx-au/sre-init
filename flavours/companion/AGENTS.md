# Sentinel Companion SRE — Agent Orientation (`companion`)

This project is a **Sentinel Companion** (`snlite`) M7+ SRE built on the **Yin-Yang standalone survival principle**: the SRE holds durable local state, deterministic Lua flows, and explicit capability boundaries so workflows continue to operate cleanly without depending on a single AI chat session.

Read installed skills under `.claude/skills/` (`sre-core`, `sre-lua`, `sre-companion`) before authoring or modifying flows.

## Companion Architecture & Boundaries

- **`agent.*` namespace:** Personal automation and agent-helper kits live under `agent.<name>/` (starting with `agent.starter/`).
- **C3 review boundaries:** Sensitive or side-effecting actions require operator approval through `snlite -p . review --ui`. Never attempt to bypass operator review or policy checks.
- **Outbound HTTP allowlist:** All `sn.http.*` calls are denied by default unless the target origin is explicitly listed under `outbound.origins` in `sentinel.yaml`.
- **Opaque secrets:** Pass credentials only via `sn.secret.ref("<name>")` in capability options. Raw secret values are never exposed to Lua.

## Verification Commands

- Validate SRE and compile all kits: `snlite -p . sre validate`
- Run all YAML fixtures and Lua unit tests: `snlite -p . sre test`

## Documentation

Refer to [docs.ndx-sentinel.com](https://docs.ndx-sentinel.com) for the full Sentinel Companion and M7+ Lua runtime reference.
