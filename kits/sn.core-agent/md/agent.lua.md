# agent Skill

## Purpose

Thin orchestration over harness primitives: compose persona, hydrate memory, optionally prepend RAG context, and call `sn.ai.chat`. Keeps flows free of duplicated agent wiring.

## Function

- `sn.md.agent.run(params)` → `result, err`

## Parameters

| Field | Required | Description |
| --- | --- | --- |
| `prompt` or `message` | Yes | User turn text |
| `agent_id`, `session_id` | When using memory | Passed to `sn.md.agent_memory` |
| `persona` | No | Table for `sn.md.persona_templates.compose` |
| `rag` | No | Table with `query` (defaults to user message), `limit`, and optional `sn.rag.search` filters |
| `model`, `provider`, `tools` | No | Forwarded to `sn.ai.chat` |
| `temperature`, `max_tokens`, `system` | No | Optional `sn.ai.chat` overrides |
| `memory_limit` | No | Recent turn cap (default 12, max 200) |

## Returns

`{ ok = true, reply, usage?, model?, rag_hits? }` on success. `rag_hits` is a citation list when RAG returned results.

## Failure Modes

- `"sn.ai is unavailable"` when the AI subsystem is not registered.
- `"prompt or message is required"` for missing user input.
- Errors from `sn.ai.chat` (e.g. `"sn.ai is disabled"`) pass through unchanged.
- Memory and RAG degrade silently when their subsystems are disabled; the turn still runs when AI is available.