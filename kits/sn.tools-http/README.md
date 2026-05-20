# sn.tools-http

Starter tool kit for exposing HTTP-backed operations to agents with validated tool schemas.

## Included Components

- `cn/http_json.lua`: JSON-first HTTP helper for GET and POST requests.
- `md/tool_bundle.lua`: tool-definition factory that returns `name`, `description`, `parameters`, and `target`.

## Skill Twins

- `cn/http_json.lua.md`
- `md/tool_bundle.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current AI baseline | Uses `sn.cn.*` and `sn.md.*` namespaces |
| `sn.http` | Required | Connector returns clear error if unavailable |
| `sn.json` | Optional | Falls back to raw body when JSON encoder is absent |

## Test Coverage

- `cn/http_json_test.lua`
- `md/tool_bundle_test.lua`
