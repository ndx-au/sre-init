# control_plane Module Skill

## Purpose

Define the phase-0 control-plane assumptions for `sn.wp-central`.

## Main API

- `sn.md.wp_central.phase0_contract()`
- `sn.md.wp_central.status_snapshot()`

## Guarantees

- `sn.wp-central` is the only supported ingress boundary
- tailnet `wp-admin` traffic targets the harness, not the raw WordPress container
- central is the authority for canonical routes and asset publication

`ingress.harness_only` is true. The dedicated harness port owns public and admin ingress.
