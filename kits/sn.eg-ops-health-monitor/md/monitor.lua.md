Shared monitoring module for `sn.eg-ops-health-monitor`.

Responsibilities:

- bootstrap default local harness targets
- manage target registration
- run HTTP checks and persist history
- build summary/status payloads for UI and challenger probes

Secrets:

- none

Database tables:

- `monitor_targets`
- `monitor_runs`

Main API:

- `sn.md.ops_health_monitor.bootstrap()`
- `sn.md.ops_health_monitor.add_target(params)`
- `sn.md.ops_health_monitor.run_checks()`
- `sn.md.ops_health_monitor.status()`
- `sn.md.ops_health_monitor.history(limit)`

