# sn.core-agent

Base agent kit for projects that need a clean starting point for persona prompts, memory access, and inbound webhook normalization.

## Included Components

- `md/agent.lua`: orchestrates persona, memory, optional RAG, and `sn.ai.chat` via `sn.md.agent.run`.
- `md/agent_memory.lua`: thin wrappers around `sn.memory` with validation and sane defaults.
- `md/persona_templates.lua`: deterministic system-prompt composition helpers.
- `fl/assistant.lua`: minimal flow that delegates to `sn.md.agent.run`.
- `fl/webhook_receiver.lua`: webhook-to-session normalization flow for chat-style agent entrypoints.

## Skill Twins

- `md/agent.lua.md`
- `md/agent_memory.lua.md`
- `md/persona_templates.lua.md`
- `fl/assistant.lua.md`
- `fl/webhook_receiver.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current Agentic AI baseline | Uses standard `sn` namespace conventions |
| `sn.ai` | Required for `sn.md.agent.run` | Returns `"sn.ai is unavailable"` when disabled |
| `sn.memory` | Optional | Memory steps skipped when unavailable; `agent_memory` returns clear errors on direct use |
| `sn.rag` | Optional | RAG context omitted when search is unavailable |
| `ctx` | Optional | Flow works with plain params in tests or harness |

## Test Coverage

- `md/agent_test.lua`
- `md/agent_memory_test.lua`
- `md/persona_templates_test.lua`
- `fl/assistant_test.lua`
- `fl/webhook_receiver_test.lua`
