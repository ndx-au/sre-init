---
name: sre-forms
description: >
  Form development reference for Sentinel SRE projects. Use this skill when creating or
  editing form YAML files (fm/ directories), defining field types and validation rules,
  writing Go text/template responses (tp/ directories), configuring the template pipeline
  (go-tpl-lua-before/after, variables), wiring forms to flows via events.yaml, accessing
  form data in Lua (ctx.fm, ctx.data), or working with form cache and page embedding.
paths:
  - "**/fm/**/*.yaml"
  - "**/tp/**/*.gohtml"
  - "**/events.yaml"
  - "kits/**/fm/**"
  - "kits/**/tp/**"
  - "kits/**/events.yaml"
  - "**/*.yaml"
---


# Form YAML, Field Types, Templates, Events

## File Locations

| File | Purpose |
|------|---------|
| `{ns}.{name}/fm/{name}.yaml` | Form definition |
| `{ns}.{name}/tp/{template}.gohtml` | Go text/template for response |
| `{ns}.{name}/events.yaml` | Wire form submissions to flows |

Stub is inferred from the kit and filename: `kf.{ns}.{name}.{filename-without-ext}`

---

## Form YAML Schema

```yaml
name: "Contact Form"
description: "Contact us"
stub: "kf.sn.mykit.contact"     # auto-inferred if omitted
password: "bcrypt_hash"          # optional: password-protect the form
public: true                     # true = no auth required (default: false)
static-cache-ttl: 0              # 0=forever, -1=no cache, N=seconds
on-submit: "thankyou"            # template name to render on submit

fields:
  - name: email
    label: "Email Address"
    type: email
    required: true
    placeholder: "you@example.com"
    validation:
      pattern: "^[^@]+@[^@]+$"

  - name: message
    label: "Message"
    type: textarea
    required: true
    validation:
      min_length: 10
      max_length: 2000

  - name: age
    label: "Age"
    type: number
    validation:
      min_value: 18
      max_value: 120

  - name: attachment
    label: "File"
    type: file
    validation:
      max_size_mb: 10
      mime_types: ["image/png", "image/jpeg", "application/pdf"]

variables:
  greeting: |
    local name = ctx.data and ctx.data.name or "visitor"
    return "Hello, " .. name

go-tpl-lua-before: |
  -- Lua code run before template render
  -- Can call ctx.get/set, sn.db.query, etc.

go-tpl-lua-after: |
  -- Lua code run after template render
```

---

## Field Types

| Type | Go type | Notes |
|------|---------|-------|
| `text` | string | |
| `email` | string | HTML5 email validation |
| `number` | float64 | coerced from string |
| `password` | string | not echoed in templates |
| `textarea` | string | multiline |
| `select` | string | requires `options` list |
| `multiselect` | []string | multiple values |
| `checkbox` | bool | true if checked |
| `date` | string | ISO 8601 |
| `file` | string | upload ID (UUID) |
| `hidden` | string | not shown in form |

### Field with Options
```yaml
- name: priority
  label: "Priority"
  type: select
  options:
    - value: low
      label: "Low"
    - value: high
      label: "High"
  default: low
```

---

## Validation Schema

```yaml
validation:
  pattern: "^[a-z]+$"       # regex
  min_length: 1
  max_length: 500
  min_value: 0              # numeric fields
  max_value: 100
  max_size_mb: 5            # file fields
  mime_types:               # file fields
    - "image/png"
    - "image/jpeg"
```

Server-side validation runs on submit. `ValidationJSON` is available in templates for client-side hints.

---

## Template Reference

Templates use Go `text/template` syntax. Location: `{ns}.{name}/tp/{name}.gohtml`

```html
<!-- Available context variables -->
{{.email}}                         <!-- form field value -->
{{.message}}
{{.flow_name.key}}                 <!-- return value from flow "flow_name", key "key" -->
{{.UUID}}                          <!-- unique submission UUID -->
{{.Timestamp}}                     <!-- submission timestamp -->
{{.ValidationJSON}}                <!-- JSON of validation errors -->
{{.URLStub}}                       <!-- form URL stub -->
{{.data.email}}                    <!-- form field value exposed to template context -->

<!-- Variable from variables map -->
{{.greeting}}
```

### Template Pipeline

1. `go-tpl-lua-before` Lua snippet runs (can read/write ctx)
2. `variables` map entries evaluated (Lua snippets returning values)
3. Go `text/template` rendered with full context
4. `go-tpl-lua-after` Lua snippet runs

---

## Form URLs

| Action | URL |
|--------|-----|
| Render form | `GET /kt/{ns}/{name}/fm/{form}` |
| Submit form | `POST /kt/{ns}/{name}/fm/{form}` |

Route segment `{form}` comes from the form file name, e.g. `contact` for `fm/contact.yaml`.

---

## Wiring to Flows (events.yaml)

```yaml
# {ns}.{name}/events.yaml
events:
  "kf.sn.mykit.contact":
    flows:
      - "sn-mykit:handle-contact"
      - "sn-notify:send-email"
```

Multiple flows execute in parallel. Results aggregated into template context.

---

## Accessing Form Data in Flows

```lua
function main()
  -- ctx.fm is read-only, set by form submission
  -- Access pattern: ctx.fm["kf.{ns}.{name}.{form}"].{field}
  local email   = ctx.fm["kf.sn.mykit.contact"].email
  local message = ctx.fm["kf.sn.mykit.contact"].message

  -- Shortcut: ctx.data provides direct access to form fields
  local email2 = ctx.data.email  -- same value, no stub key needed

  ctx.log("info", "new contact from " .. email)
end
```

---

## Page Embedding

```yaml
# In kit page config:
page: pagename
position: main
```

Embeds the form into a kit UI page at the specified position.

---

## Cache Behavior

| `static-cache-ttl` | Behavior |
|--------------------|---------|
| `0` | Cache forever (static forms that never change) |
| `-1` | No cache (always fresh) |
| `N` | Cache for N seconds |

Cache stored at `.sentinel/data/cache/fm-{stub}-{uuid}`.
