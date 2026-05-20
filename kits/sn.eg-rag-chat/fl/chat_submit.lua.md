# chat_submit

Processes kit form submissions for the `sn.agent-chat` demo app.

Behavior:

- Normalizes form input from the kit form submission context
- Persists user and assistant turns into `sn.memory`
- Calls `sn.ai.chat` when AI is available
- Falls back to a deterministic but domain-specific assistant reply when AI is unavailable
- Returns transcript and memory status for HTTP regression assertions
