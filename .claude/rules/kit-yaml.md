---
name: kit-yaml-conventions
description: Rules for kit.yaml manifests. Harness uses directory presence + fl/ etc for discovery.
paths:
  - "**/kit.yaml"
  - "kits/**/kit.yaml"
  - "*.*-*/kit.yaml"
---

# kit.yaml Conventions

- `kit.yaml` is a minimal identity manifest only.
- **Do not** enumerate flows, modules, forms, or other files inside `kit.yaml`.
- The harness auto-discovers all `fl/*.lua` (and other standard subdirs) at startup.
- Flow identity is derived from path: `{ns}.{name}/fl/foo.lua` becomes flow ID `ns-name:foo`.

See also: `kits/AGENTS.md` (nested) and root AGENTS.md layout section.
