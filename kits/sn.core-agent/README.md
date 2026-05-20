# sn.core-agent

Base agent kit for projects that need a clean starting point for persona prompts, memory access, and inbound webhook normalization.

## Included Components

- `md/agent_memory.lua`: thin wrappers around `sn.memory` with validation and sane defaults.
- `md/persona_templates.lua`: deterministic system-prompt composition helpers.
- `fl/webhook_receiver.lua`: webhook-to-session normalization flow for chat-style agent entrypoints.

## Skill Twins

- `md/agent_memory.lua.md`
- `md/persona_templates.lua.md`
- `fl/webhook_receiver.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current Agentic AI baseline | Uses standard `sn` namespace conventions |
| `sn.memory` | Optional but recommended | Wrapper returns clear error if memory is disabled |
| `ctx` | Optional | Flow works with plain params in tests or harness |

## Test Coverage

- `md/agent_memory_test.lua`
- `md/persona_templates_test.lua`
- `fl/webhook_receiver_test.lua`
