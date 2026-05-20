# Storage points

**Storage points** register S3-compatible buckets for CMS asset URLs, backup uploads, and operator-managed media — keeping large binaries out of git.

Configure via dashboard **Storage** page or `/st` API. Credentials live in the vault.

---

## Why storage points

| Problem | Solution |
|---------|----------|
| Git bloat from images/video | Store blobs in object storage |
| Portable Markdown | Write `/img/hero.jpg` in content; expand to CDN URL at render |
| Backup retention | Upload `.sentinel/backups/` artifacts to a bucket |

---

## Providers

All use the S3 API:

| Provider | `provider` value | Endpoint notes |
|----------|------------------|----------------|
| AWS S3 | `s3` | Leave endpoint blank (region defaults) |
| Backblaze B2 | `b2` | `s3.{region}.backblazeb2.com` |
| Garage (self-hosted) | `garage` | Your Garage server URL |

---

## Stubs

Each storage point has a short **stub** used as a URL prefix in CMS content:

| Stub | Typical use |
|------|-------------|
| `img` | Images |
| `vid` | Video |
| `dl` | Downloads |
| `assets` | Static files |

**In Markdown:** `/img/photo.jpg`

**Expanded at render:**

```
https://cdn.example.com/media/photo.jpg
```

Formula: `{public_url}{path_prefix}{filename}`

**Stub rules:** lowercase alphanumeric + hyphens, 1–32 chars, unique per SRE.

---

## Configuration fields

| Field | Purpose |
|-------|---------|
| `stub` | URL prefix (`/img/...`) |
| `bucket` | Bucket name |
| `region` | Provider region |
| `endpoint` | S3 API endpoint (required for B2/Garage) |
| `public_url` | Browser-facing CDN base URL |
| `path_prefix` | Optional key prefix inside bucket |
| `access_key` / `secret_key` | Stored in vault, not plain config |

**Endpoint vs public_url:** endpoint is for S3 API calls; public_url is what browsers fetch (often Cloudflare or custom CDN domain).

---

## Backups

When creating a backup plan, select a storage point to upload artifacts after local write under `.sentinel/backups/`.

---

## Flows

```lua
-- List storage metadata (exact API per harness version)
local points = sn.st.list()
```

Prefer CMS stub paths in content over hardcoding CDN URLs in git.

---

## Local config file

`storage-points.local.json` at SRE root (gitignored) may hold endpoint definitions for air-gapped setups — keep credentials in vault.

---

## Dashboard walkthrough

1. Open **Storage** → add storage point
2. Enter stub, bucket, public URL, provider
3. Save secrets to vault
4. Reference `/stub/path` in `ct/` Markdown
5. Verify expansion on `/ct` render or CMS preview
