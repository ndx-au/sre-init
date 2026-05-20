Subscribes to the built-in `sentinel.license.expiration` event that Sentinel emits when marketplace phone-home enters grace.

Default behavior is intentionally safe:

- parse the event payload
- log a warning
- return a stub notification result

Org administrators can replace the stub in `send_email_stub()` with a real connector call once they decide how they want license warning emails delivered.
