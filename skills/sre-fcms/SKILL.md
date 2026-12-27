---
name: sre-fcms
description: >
  Authoring File CMS (fcms) sites on Sentinel Server: ct/*.md content,
  pg/*.yaml pages, tp/*.gohtml templates, pb/* static assets, and fm/*.yaml
  forms wired to fl/*.lua via fl/*.yaml kf.* event sidecars. Activate when
  editing File CMS content, pages, templates, or forms.
paths:
  - "**/ct/**/*.md"
  - "**/pg/**/*.yaml"
  - "**/tp/**/*.gohtml"
  - "**/pb/**"
  - "**/fm/**/*.yaml"
---

# Sentinel File CMS (`fcms`) — Server Authoring

File CMS (`fcms`) is a Sentinel Server content plane (`edition: server`) that
serves Git-versioned Markdown content, Go HTML templates, static assets, and
native forms directly from a kit directory.

## Kit Directory Layout for `fcms`

```text
<ns>.<name>/
  kit.yaml
  ct/<slug>.md           # Markdown content with YAML frontmatter
  pg/<page>.yaml         # Page route and template bindings
  tp/<layout>.gohtml     # Go html/template views
  pb/<asset>             # Static public assets (CSS, images, JS)
  fm/<form>.yaml         # Form schema definition
  fl/<handler>.lua       # M7 flow handling form submissions
  fl/<handler>.yaml      # Sidecar subscribing to kf.<ns>.<name>.<form>
  fl/<handler>.lua.md    # Skill twin for the handler flow
  test/<suite>.yaml      # Deterministic integration fixture (submit: <form>)
```

## Content (`ct/*.md`), Pages (`pg/*.yaml`), Templates (`tp/*.gohtml`) & Assets (`pb/*`)

- **`ct/*.md`**: Author Markdown with YAML frontmatter (`title`, `slug`, `date`,
  `draft`, custom metadata). Sentinel Server indexes `ct/` into the derived
  `.sentinel/cms.db` cache automatically on load/reload.
- **`pg/*.yaml`**: Define page routes, content queries, and template bindings.
- **`tp/*.gohtml`**: Standard Go `html/template` files (auto-escaped by default).
- **`pb/*`**: Static files served directly without template execution.

## Forms (`fm/*.yaml`) Wired to Flows (`fl/*.lua` + `fl/*.yaml`)

1. Define the form fields and validation rules in `fm/<form>.yaml`.
2. Create an M7 flow in `fl/<handler>.lua` returning `return function(ctx)` that
   reads submitted fields from `ctx.input` and persists or emits as needed (e.g.
   parameterized `sn.db.exec`, `sn.mail.send` with `sn.secret.ref`, or
   `sn.event.emit`).
3. Subscribe the flow to the form's `kf.*` topic in `fl/<handler>.yaml`:

```yaml
name: handle-contact
description: Store contact form submissions
triggers:
  - name: contact-form
    event: "kf.sn.fcms-site.contact"
requires:
  - db
```

4. Add a non-empty `fl/<handler>.lua.md` skill twin.

## Validation & Deterministic Form Testing

Test form submission end-to-end in `test/<suite>.yaml` using `submit:` and
`data:` against disposable SQLite, then validate and run tests before reload:

```bash
sentinel sre validate -p .
sentinel sre test -p .
sentinel harness reload -p .
```
