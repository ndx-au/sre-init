# fl/contact_submit.lua

M7 form handler subscribed to `kf.sn.fcms-site.contact`. Normalizes and validates contact form input using `lib.content` and persists valid submissions in SQLite.

## Input

- `name` (string): Sender name.
- `email` (string): Sender email address.
- `message` (string): Message body.

## Output

- `{ accepted = true, email = "<normalized>" }` on success.
- `{ accepted = false, error = "<reason>" }` on validation error.
