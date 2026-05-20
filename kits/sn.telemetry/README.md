# sn.telemetry

Starter telemetry kit for harness-level awareness events emitted by Sentinel itself.

Current scope:

- subscribes to `sentinel.license.expiration`
- logs a warning when phone-home enters the 48-hour grace period
- includes a stub where the org administrator can wire an email connector later

This kit is intentionally minimal. It gives each org a built-in place to react to DRM and other operational events without Sentinel forcing a specific notification provider.

## Included Components

- `fl/license_expiration_notice.lua`: subscribes to Sentinel's built-in license grace event and returns a stub notification result.

## Skill Twins

- `fl/license_expiration_notice.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current event bus support | Relies on the built-in `sentinel.license.expiration` event |
| Email delivery | Optional | Replace the stub with an actual email connector when ready |

## Test Coverage

- `fl/license_expiration_notice_test.lua`
