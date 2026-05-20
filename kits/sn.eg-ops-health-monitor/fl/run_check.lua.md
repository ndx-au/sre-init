Runs the monitor check cycle for all enabled targets.

Triggers:

- cron every 2 minutes
- webhook `/wh/ops-health/run-check`

Behavior:

- loads monitor targets from SQLite
- performs HTTP GET checks
- stores each run in `monitor_runs`
- returns aggregate pass/fail summary
