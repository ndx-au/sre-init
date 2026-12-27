# sn.ops-starter

M7-native Sentinel Server automation starter kit demonstrating:

- **Sidecar triggers (`fl/*.yaml`)**: `cron` (`*/5 * * * *`), `webhook` (`/ops/health-check`), and `event` (`kf.sn.ops-starter.health_degraded`).
- **Capabilities**: `http`, `secret` (opaque `sn.secret.ref`), `db` (parameterized SQLite), `event` (`sn.event.emit`), `json`, and `log`.
- **Pure Lua helpers (`lib/health.lua`)**: Reusable health classification and record construction with adjacent `*.lua.md` skill twins.
- **Isolated tests (`test/`)**: Declarative `flowtest` YAML fixture (`test/health_check.yaml`) with mock HTTP + stub secrets, plus Lua unit tests (`test/health_test.lua`).

## Running Tests

From an SRE root containing `sn.ops-starter`:

```bash
sentinel sre validate -p .
sentinel sre test -p .
```
