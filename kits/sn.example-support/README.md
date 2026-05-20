# sn.example-support

Example customer-support kit that demonstrates an end-to-end flow built on Sentinel agent patterns.

## Included Components

- `md/ticket_policy.lua`: urgency and escalation rules for inbound support tickets.
- `fl/handle_ticket.lua`: customer-support response flow with optional AI integration.

## Skill Twins

- `md/ticket_policy.lua.md`
- `fl/handle_ticket.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current AI baseline | Works with or without live `sn.ai` during local testing |
| `sn.ai` | Optional | Flow falls back to deterministic text when AI is disabled |

## Test Coverage

- `md/ticket_policy_test.lua`
- `fl/handle_ticket_test.lua`
