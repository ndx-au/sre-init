# `fl/record_note.lua` — Structured Note Storage Flow

M7 flow entrypoint (`agent-starter:record_note`) that stores and lists structured notes in the kit's isolated SQLite database using parameterized queries.

## Input

- `action` (optional string): `"add"` (default) or `"list"`.
- `title` (string, required for `"add"`): Non-empty note title.
- `body` (string, required for `"add"`): Non-empty note body.
- `tags` (optional string array): Optional list of string tags stored as JSON.

## Capabilities

Declares `requires: [db, json, log]` in `fl/record_note.yaml`.
