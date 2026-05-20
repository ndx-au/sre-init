# edge_contract Module Skill

## Purpose

Define the phase-0 downstream rendering and replication assumptions for `sn.wp-edge`.

## Main API

- `sn.md.wp_edge.phase0_contract()`
- `sn.md.wp_edge.status_snapshot()`

## Guarantees

- edge depends on `sn.wp-central`
- edge consumes canonical assets and routes from central
- edge does not own source-side asset publication
