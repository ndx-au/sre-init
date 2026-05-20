# sn.eg-ops-health-monitor

Example operations monitoring kit inspired by common n8n HTTP health-check workflows.

It provides:

- a simple operator page at `/kt/sn/eg-ops-health-monitor/`
- persisted monitor targets in kit SQLite
- scheduled and manual health checks
- JSON status and history endpoints for challenger probes
- a form-driven target registration path

Primary routes:

- `/kt/sn/eg-ops-health-monitor/`
- `/kt/sn/eg-ops-health-monitor/fm/add-target`
- `/wh/ops-health/status`
- `/wh/ops-health/history`
- `/wh/ops-health/run-check`

This example is intentionally low-friction:

- no external SaaS credentials
- no external network dependency required
- default targets point at the local Sentinel harness

## Included Components

- `md/monitor.lua`: target registry, check execution, history persistence, and status rollups.
- `fl/add_target.lua`: form-driven target registration flow.
- `fl/run_check.lua`: scheduled/manual health-check execution flow.
- `fl/status.lua`: current status webhook flow.
- `fl/history.lua`: recent run history webhook flow.

## Skill Twins

- `md/monitor.lua.md`
- `fl/add_target.lua.md`
- `fl/run_check.lua.md`
- `fl/status.lua.md`
- `fl/history.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | HTTP + kit SQLite enabled | Stores monitor state locally and probes HTTP targets |
| `sn.http` | Required for live checks | Tests stub this dependency for deterministic coverage |

## Test Coverage

- `md/monitor_test.lua`
- `fl/add_target_test.lua`
- `fl/run_check_test.lua`
- `fl/status_test.lua`
- `fl/history_test.lua`
