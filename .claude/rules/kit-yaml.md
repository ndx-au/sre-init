---
name: kit-yaml-conventions
description: Rules for M7+ kit.yaml manifests. Harness uses directory presence + fl/ and lib/ for discovery.
paths:
  - "**/kit.yaml"
  - "kits/**/kit.yaml"
  - "flavours/**/kit.yaml"
---

# kit.yaml Conventions (M7+)

- `kit.yaml` is a minimal identity manifest only (`namespace`, `name`, `version`, `description`).
- Directory name must match `{namespace}.{name}` (for example `agent.starter`, `sn.ops-starter`).
- **Do not** declare `events:` in `kit.yaml` — declare triggers in `fl/<name>.yaml` sidecars instead.
- **Do not** enumerate flows or libraries inside `kit.yaml`; the harness auto-discovers `fl/*.lua`, `fl/*.yaml`, `lib/*.lua`, and `test/`.

See also: `kits/AGENTS.md` and `docs/decisions/0003-multi-flavour-monorepo.md`.
