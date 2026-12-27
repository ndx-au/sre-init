# Sentinel File CMS (FCMS) SRE

A boilerplate Sentinel Server Runtime Environment (`fcms` flavour) pre-wired with the M7 `sn.fcms-site` File CMS starter kit.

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

## Layout

- `sentinel.yaml` — SRE configuration (`default_kit: sn.fcms-site`).
- `sn.fcms-site/` — M7 File CMS kit (`ct/`, `pg/`, `tp/`, `pb/`, `fm/`, `fl/`, `lib/`, `test/`).
- `shared/` — Cross-kit Lua helper modules (`require("shared.<name>")`).
- `test/` — Project-level integration tests.

## Documentation

See the [Sentinel CMS Documentation](https://docs.ndx-sentinel.com/sentinel-cms) for full FCMS content, template, and form guides.
