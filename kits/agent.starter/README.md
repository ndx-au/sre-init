# `agent.starter` Kit

An M7-native starter kit for **Sentinel Companion** (`snlite`) and **Sentinel Server** (`sentinel`).

## Flows

- `agent-starter:hello` (`fl/hello.lua`) — Normalizes an optional caller name via `lib/greet.lua`, logs the greeting, and returns a structured response.
- `agent-starter:record_note` (`fl/record_note.lua`, `fl/record_note.yaml`) — Stores and lists structured notes with JSON-encoded tags in the kit's isolated SQLite database using parameterized queries.

## Capabilities Used

- `db` — Kit-scoped SQLite storage (`sn.db.exec`, `sn.db.query`).
- `json` — Structured JSON encoding/decoding and explicit array marking (`sn.json.encode`, `sn.json.decode`, `sn.json.array`).
- `log` — Structured invocation logging (`sn.log.info`).

## Testing

Run the declarative YAML fixtures (`test/hello.yaml`, `test/record_note.yaml`) and Lua unit tests (`test/greet_test.lua`):

```bash
snlite -p . sre test
# or on Sentinel Server:
sentinel sre test -p .
```
