# Sentinel Companion SRE (`companion`)

A personal **Yin-Yang** Sentinel Companion Runtime Environment for `snlite` and local AI coding harnesses. Your Companion SRE owns durable local state, audited capabilities, and operator-approved workflows that survive independently of any single AI session.

## Quickstart

Validate the SRE and run the starter kit test suite:

```bash
snlite -p . sre validate
snlite -p . sre test
```

Initialize operator authority and pair a local AI client:

```bash
snlite -p . operator init
snlite -p . client add
```

Start the Companion harness, review pending C3 actions, or connect via MCP:

```bash
snlite -p . harness start
snlite -p . review --ui
snlite -p . mcp
```

## Included Starter Kit

- `agent.starter/` — M7 starter kit demonstrating `fl/hello.lua`, `fl/record_note.lua` (parameterized SQLite storage), `lib/greet.lua`, and `test/` fixtures and unit tests.

## Documentation

Full Companion and M7+ runtime documentation lives at [docs.ndx-sentinel.com](https://docs.ndx-sentinel.com).
