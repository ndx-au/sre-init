# agent_memory Skill

## Purpose
Normalize `sn.memory` access for starter agents so flows do not duplicate validation and defaulting logic.

## Functions

- `sn.md.agent_memory.get_recent(params)`
- `sn.md.agent_memory.append_turn(params)`

## Expected Inputs

- `agent_id`
- `session_id`
- `limit` for reads
- `role` and `content` for writes

## Failure Modes

- Returns `"sn.memory is unavailable"` when the memory subsystem is disabled.
- Returns explicit validation errors for missing identifiers or content.
