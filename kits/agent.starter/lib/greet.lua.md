# `lib/greet.lua` — Greeting & Note Validation Helpers

Pure Lua helper module loaded via `require("greet")` from flows and unit tests in `agent.starter`.

## Exports

- `normalize_name(name)` — Trims whitespace from `name` and defaults to `"world"` when empty or non-string.
- `build_greeting(name)` — Returns `"Hello, <normalized_name>!"`.
- `validate_note(title, body)` — Trims and validates non-empty `title` and `body`, returning `{ title = ..., body = ... }, nil` on success or `nil, "<reason>"` on failure.
