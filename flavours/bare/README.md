# Minimal Sentinel Runtime Environment (`bare`)

A clean M7+ Sentinel Runtime Environment (SRE) skeleton compatible with both **Sentinel Server** (`sentinel`) and **Sentinel Companion** (`snlite`).

## Quickstart

Validate your SRE structure and run tests:

```bash
sentinel sre validate -p .
sentinel sre test -p .
```

Or with Sentinel Companion:

```bash
snlite -p . sre validate
snlite -p . sre test
```

## Layout

- `sentinel.yaml` — SRE configuration manifest.
- `shared/` — Project-wide Lua modules (`require("shared.<name>")`).
- `test/` — Project-level M7 `flowtest` YAML fixtures and `*_test.lua` unit tests.
- `<namespace>.<kit>/` — Add M7 kits here (`kit.yaml`, `fl/*.lua`, `fl/*.yaml`, `lib/*.lua`, `test/`).
- `.claude/skills/` — Installed agent skills for authoring M7 flows.

## Documentation

Full operator and authoring documentation lives at [docs.ndx-sentinel.com](https://docs.ndx-sentinel.com).
