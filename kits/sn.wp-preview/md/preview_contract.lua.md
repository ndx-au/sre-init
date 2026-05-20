# preview_contract Module Skill

## Purpose

Define the phase-0 preview rendering and template source contract for `sn.wp-preview`.

## Main API

- `sn.md.wp_preview.phase0_contract()`
- `sn.md.wp_preview.status_snapshot()`

## Guarantees

- preview depends on `sn.wp-central` as source authority
- preview fetches drafts live from WordPress REST API (no page cache)
- preview is the canonical template source; edge consumes via dispatch folder
- template dispatch folder is `_data/wp-edge-kit` with `tp`, `pb`, `pg` synced dirs

## Dependencies

- `sn.wp-central` must be running on the same harness
- WordPress REST API must be reachable for draft content
