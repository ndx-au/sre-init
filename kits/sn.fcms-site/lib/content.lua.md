# lib/content.lua

Pure Lua helper module for `sn.fcms-site`.

## Exports

- `normalize_contact(input)` — Trims `name`, `email`, and `message`, and lowercases `email`.
- `validate_contact(entry)` — Returns `true, nil` when valid, or `false, reason` (`missing_name`, `invalid_email`, `missing_message`).
