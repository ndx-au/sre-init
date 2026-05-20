# sn.example-itops

Example IT operations kit that shows incident triage backed by deterministic policy and optional runbook retrieval.

## Included Components

- `md/incident_policy.lua`: severity rules for infrastructure incidents.
- `fl/incident_triage.lua`: incident response flow with optional `sn.rag.search` context.

## Skill Twins

- `md/incident_policy.lua.md`
- `fl/incident_triage.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current RAG baseline | Works without live RAG in local tests |
| `sn.rag` | Optional | Flow falls back cleanly when retrieval is unavailable |

## Test Coverage

- `md/incident_policy_test.lua`
- `fl/incident_triage_test.lua`
