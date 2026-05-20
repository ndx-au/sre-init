# Forms, events, and UI

Kits can expose **forms** (user input), **pages** (web UI), and participate in the **event bus** (internal automation).

---

## Forms (`fm/`)

Forms are YAML files in `{kit}/fm/{name}.yaml`:

```yaml
name: contact
title: Contact us
fields:
  - name: email
    type: email
    required: true
  - name: message
    type: textarea
```

Submit URL (when kit routes are mounted):

```
POST /kt/{ns}/{name}/fm/{form}
```

Each submission emits an event key:

```
kf.{namespace}.{kit}.{form}
```

Wire it in `events.yaml`:

```yaml
events:
  kf.sn.core.contact:
    flows: [sn-core:handle-contact]
```

Access submitted values in flows:

```lua
function main(params)
  local email = ctx.fm["kf.sn.core.contact"].email
end
```

See skill `sre-forms` (installed with bundles) for field types and validation.

---

## Pages and templates

| Directory | Role |
|-----------|------|
| `pg/` | Page definitions (YAML) — routes, variables, template name |
| `tp/` | Go `html/template` files |
| `pb/` | CSS, JS, images at `/kt/{ns}/{name}/pb/...` |

A kit with `pg/` is a **UI kit**. Pages can pull CMS content, form data, and flow variables.

Kit page URL:

```
GET /kt/sn/core-agent/{page}
```

When `default_kit` is set in `sentinel.yaml`, public site routing may use a catch-all instead — see [Configuration](configuration.md#keyhole-default-kit-sites).

---

## events.yaml

Central routing for internal events:

```yaml
events:
  order.completed:
    flows: [sn-billing:invoice, sn-notify:email-receipt]
  backup.run.failed:
    flows: [sn-ops:alert-on-backup-failure]
```

Emit from Lua:

```lua
sentinel.emit("order.completed", { order_id = "123", total = 99.99 })
```

Harness backup events (no manual emit required):

- `backup.schedule.synced`
- `backup.run.started`
- `backup.run.completed`
- `backup.run.failed`

---

## Webhooks vs kit webhooks

| Style | URL pattern |
|-------|-------------|
| Global | `/wh/{path}` (registered in flow `webhook("/path")`) |
| Kit-scoped | `/kt/{ns}/{name}/wh/...` |

Prefer HMAC verification for external SaaS webhooks — see [Writing flows](writing-flows.md#webhook-security).

---

## CMS-backed pages

For content-heavy sites, use `ct/` Markdown plus `/cm` (JSON) and `/ct` (HTML) routes. See [CMS](cms.md).

---

## Dashboard editing

The dashboard file browser edits kit YAML, Lua, and templates with hot-reload when enabled. Prefer git commits for production changes.
