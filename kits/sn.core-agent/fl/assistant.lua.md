# assistant Flow Skill

## Purpose

Minimal conversational entrypoint that delegates to `sn.md.agent.run` instead of inlining persona, memory, RAG, and chat wiring.

## Flow ID

`sn-core-agent:assistant`

## Params

- `message` or `prompt` (required)
- `agent_id`, `session_id` (optional; default `assistant` / `default`)
- `model`, `provider`, `tools`, `rag`, `persona`, `memory_limit` (optional; forwarded to `sn.md.agent.run`)

## Pattern

Load `md/agent` when needed, then call the orchestration module. Extend this flow with triggers or form bindings for production use.