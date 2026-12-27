# Sentinel Server Ops SRE

A boilerplate Sentinel Server Runtime Environment (`server-ops` flavour) pre-wired with the M7 `sn.ops-starter` automation kit.

## Quickstart

Validate the SRE structure and flow catalog:

```bash
sentinel sre validate -p .
```

Run the isolated `flowtest` suite (YAML fixtures and Lua unit tests):

```bash
sentinel sre test -p .
```

Start the Sentinel harness:

```bash
sentinel harness start -p .
```

Run the health check flow manually:

```bash
sentinel sre flow run sn.ops-starter/health_check -p .
```

## Layout

- `sentinel.yaml` — SRE configuration, outbound origins, and optional mesh exports.
- `sn.ops-starter/` — M7 automation kit (`fl/`, `lib/`, `test/`).
- `shared/` — Cross-kit Lua helper modules (`require("shared.<name>")`).
- `test/` — Project-level integration tests.

## Documentation

See the [Sentinel Documentation](https://docs.ndx-sentinel.com) for full configuration, capability, and operations guides.
