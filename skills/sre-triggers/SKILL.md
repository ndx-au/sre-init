---
name: sre-triggers
description: >
  Declarative fl/<name>.yaml sidecars for cron schedules, webhooks, kf.* event
  subscriptions, input schemas, limits, and required capabilities. Activate when
  configuring flow triggers or sidecar metadata.
paths:
  - "**/fl/**/*.yaml"
---

# Sentinel M7 Declarative Triggers & Sidecars (`fl/<name>.yaml`)

## Zero-Lua Discovery Guarantee

Manual flows require only `fl/<name>.lua`. When a flow needs triggers, input
validation metadata, execution limits, or declared capability requirements, add
a matching `fl/<name>.yaml` sidecar.

Listing, `sre validate`, and `harness reload` read `fl/*.yaml` without executing
any Lua instructions. Do not declare triggers in `kit.yaml` or legacy separate
event manifests.

## Sidecar Schema (`fl/<name>.yaml`)

```yaml
name: nightly-digest
description: Build and emit the daily digest
triggers:
  - name: nightly-cron
    cron: "0 2 * * *"
    timezone: "UTC"
    overlap: skip              # skip | allow
    misfire: coalesce          # coalesce | drop
    max_lateness_seconds: 300
    jitter_seconds: 15
  - name: manual-hook
    webhook: "/hooks/digest"
  - name: form-submitted
    event: "kf.acme.main.contact"   # or `topic:` (mutually exclusive with `event:`)
input:
  type: object
  description: Optional digest parameters
  required: [channel]
  properties:
    channel:
      type: string
      description: Target channel identifier
    tags:
      type: array
      items:
        type: string
limits:
  timeout: 30s
  output_bytes: 65536
requires:
  - db
  - http
```

### Trigger Rules

- Each trigger entry must specify **exactly one** target: `cron`, `webhook`, or
  `event` (alias `topic`, never both on the same entry).
- Trigger `name` values and `(type, target)` pairs must be unique within the
  sidecar.
- Form submissions emit `kf.<ns>.<kit>.<form>` events; subscribe to them with an
  `event:` trigger in the handling flow's sidecar.
- `overlap` accepts `skip` or `allow`; `misfire` accepts `coalesce` or `drop`;
  `max_lateness_seconds` and `jitter_seconds` must be non-negative integers.
- `limits.timeout` (Go duration string) and `limits.output_bytes` must be
  non-negative.
- `requires` lists capability names checked against the active edition at
  validation time (`FLOW.CAPABILITY_UNAVAILABLE` if unsupported).

## Companion vs. Server Trigger Rules

- **Sentinel Server (`sentinel` / `snprod`):** Supports `cron`, `webhook`, and
  `event` triggers; dynamic trigger proposals stage inactive and activate only
  after C3 human approval.
- **Sentinel Companion (`snlite`):** Sets `triggers.dynamic: false` in
  `/v2/capabilities`. Dynamic trigger creation/activation fails closed with
  `UNSUPPORTED`. Author and test flows on Companion, then promote the kit to
  Sentinel Server when unattended schedules or org-wide webhooks are required.
