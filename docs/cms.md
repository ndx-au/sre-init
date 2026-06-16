# CMS (git-native content)

Sentinel CMS keeps **Markdown in git** as the source of truth. The harness parses `ct/` files into a local cache and serves JSON and HTML APIs.

---

## Mental model

```
{kit}/ct/**/*.md  (git)  →  cms.db cache  →  /cm (JSON)  /ct (HTML)
                                      ↘  kit pages /kt/... (Lua + templates)
```

| Route | Use case | Lua at render? |
|-------|----------|----------------|
| `/ct/{ns}/{name}/{template}/...` | Fast public HTML, CDN-friendly | No |
| `/kt/{ns}/{name}/...` | Dynamic UI, forms, variables | Yes |
| `/cm/{ns}/{name}/...` | Editors, agents, headless JSON | N/A |

**Important:** `md/` is for **Lua modules** (`sn.md.*`). CMS content lives in **`ct/`** only.

---

## Layout

```
sn.blog/
  kit.yaml
  ct/
    hello-world.md
    guides/getting-started.md
  tp/
    post.gohtml
    listing.gohtml
  pg/
    home.yaml
```

**Slug:** path under `ct/` without `.md` — `ct/guides/start.md` → slug `guides/start`.

**URLs use slashes:** `sn/blog/...` in HTTP paths (not `sn.blog`).

---

## kit.yaml CMS fields

| Field | Purpose |
|-------|---------|
| `cms_full_html` | Include rendered HTML body in API entries |
| `cms_render_cache_ttl_sec` | `/ct` render cache TTL |
| `cms_metadata` | Folder → form mapping for metadata editor |

---

## Authoring content

Create `ct/my-post.md` with YAML frontmatter:

```markdown
---
title: My post
date: 2026-05-20
---

Body **markdown** here.
```

**API read:**

```bash
curl http://localhost:8080/cm/sn/blog/my-post
curl "http://localhost:8080/cm/sn/blog/my-post?raw=1"
```

**API write** (creates/updates git-tracked files):

```bash
curl -X PUT http://localhost:8080/cm/sn/blog/my-post \
  -H "Content-Type: application/json" \
  -d '{"body": "---\ntitle: Hi\n---\n\nHello"}'
```

---

## Templates (`/ct`)

`GET /ct/{ns}/{name}/{template}/{slug...}` renders via `tp/{template}.gohtml`.

Example template usage:

```html
<h1>{{ .post.title }}</h1>
<div>{{ safeHTML .post.full_html }}</div>
```

Set `cms_full_html: true` in `kit.yaml` when templates need pre-rendered HTML.

---

## Storage stubs in content

Reference assets with storage point stubs — `/img/photo.jpg` expands to the configured CDN URL. See [Storage](storage.md).

---

## Flows

```lua
local post = sn.cms.get("sn.blog", "guides/getting-started")
local all = sn.cms.list("sn.blog", { limit = 10 })
```

(Exact argument shapes match your harness version — check kit examples in **sn.eg-*** kits.)

---

## Cache and recovery

- Cache file: `.sentinel/cms.db` (bbolt)
- Safe to delete — harness rebuilds from `ct/` on next start
- Include `ct/` in git backup; cache is disposable

---

## Reverse proxy

Expose `/ct/...` on your public domain via Caddy/nginx. See [Deployment](deployment.md).
