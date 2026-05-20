# sn.supervisor

Supervisor starter kit for routing work across specialized agents with explicit trace metadata.

## Included Components

- `md/intent_router.lua`: keyword-based intent routing with confidence scoring.
- `fl/triage.lua`: wraps router output in a trace-friendly supervisor response.

## Skill Twins

- `md/intent_router.lua.md`
- `fl/triage.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current AI baseline | Pure Lua helpers, no provider lock-in |
| `ctx` | Optional | Flow runs with plain params in tests |

## Test Coverage

- `md/intent_router_test.lua`
- `fl/triage_test.lua`
