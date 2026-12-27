# `fl/hello.lua` — Greeting Flow

M7 flow entrypoint (`agent-starter:hello`) demonstrating `require("greet")` and structured logging via `sn.log.info`.

## Input

- `name` (optional string) — Name to greet. Defaults to `"world"` when omitted or blank.

## Output

Returns `{ ok = true, name = "<normalized>", greeting = "Hello, <normalized>!" }`.
