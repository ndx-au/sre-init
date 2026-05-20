# webhook_receiver Flow Skill

## Purpose
Normalize inbound webhook payloads into a predictable agent session envelope.

## Flow ID

`sn-core-agent:webhook_receiver`

## Inputs

- `payload`
- optional `peer_id`, `session_id`, `event_type`, `route`, `content`

## Output

- `accepted`
- `peer_id`
- `session_id`
- `event_type`
- `route`
- `memory_seed`
