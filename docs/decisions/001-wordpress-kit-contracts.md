# WordPress ingress and repository contracts

Accepted for the P02 starter kits on 2026-12-14.

## Ingress

The harness WordPress port owns public and administrative access. The raw container remains host-local. The Central status snapshot exposes this existing policy through `ingress.harness_only`. The flag describes the expected topology. Operators must still verify the deployed routes.

## Shared repository

Preview and Edge install independently. Each ships its own copy of the same SQLite adapter, its documentation and its contract tests. This keeps an offline Edge installation independent of Central and avoids a new runtime dependency. The maintenance cost is that every adapter change must land in both directories.

Run `scripts/check-wp-parity.sh` from the source checkout and run `sentinel sre test sn.wp-preview -p .` and `sentinel sre test sn.wp-edge -p .` from a disposable project containing both kits. The first check detects one-sided edits. The harness tests exercise ordered parameter tables, content writes, media, taxonomy links and checkpoints. The standalone runner can reuse a database across suites, so the repository fixtures use SQLite temporary tables. The live adapter continues to use persistent tables.
