# sn.eg-rag-chat

Example retrieval-backed chat app for Sentinel's agentic runtime.

It exposes a simple chat page backed by:

- `sn.memory` for conversation persistence
- `sn.rag.search` for context retrieval
- `sn.ai.chat` when AI is enabled and configured
- a deterministic rule-based assistant fallback when AI is unavailable
- a kit form and response template for full HTTP submission coverage

Routes:

- `/kt/sn/eg-rag-chat/`
- `/kt/sn/eg-rag-chat/fm/chat`

## Included Components

- `fl/chat_submit.lua`: form-driven retrieval-backed chat flow.
- `tp/home.html`: operator-facing chat page for fast UAT.
- `tp/chat-response.html`: response page with transcript, citations, and AI telemetry.

## Skill Twins

- `fl/chat_submit.lua.md`
- `fl/chat_submit_test.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | `sn.core-agent` and `sn.core-rag` installed | Declared as kit dependencies |
| `sn.ai` | Optional | Flow falls back to deterministic replies when AI is unavailable |
| `sn.memory` | Optional but recommended | Transcript persistence is exercised when available |

## Test Coverage

- `fl/chat_submit_test.lua`
