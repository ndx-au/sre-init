if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.wp_normalize = sn.md.wp_normalize or {}

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

--- Extract .rendered from a WordPress field object, defaulting to "".
function sn.md.wp_normalize.rendered(field)
  if type(field) == "table" and field.rendered then
    return tostring(field.rendered)
  end
  return ""
end

--- Safe integer coercion with a fallback default.
function sn.md.wp_normalize.safe_int(val, default)
  local n = tonumber(val)
  if n then
    return math.floor(n)
  end
  return default or 0
end

-- ---------------------------------------------------------------------------
-- Content hash
-- ---------------------------------------------------------------------------

--- Deterministic fingerprint over mutable content fields.
--- Used for idempotent upsert detection (equality comparison, not security).
function sn.md.wp_normalize.content_hash(row)
  local parts = {
    row.title    or "",
    row.content  or "",
    row.excerpt  or "",
    row.status   or "",
    row.slug     or "",
    row.modified_gmt or "",
  }
  return table.concat(parts, "|")
end

-- ---------------------------------------------------------------------------
-- Post / Page normalization
-- ---------------------------------------------------------------------------

local function normalize_post_or_page(wp, post_type)
  local rendered = sn.md.wp_normalize.rendered
  local safe_int = sn.md.wp_normalize.safe_int

  -- Embedded author name
  local author_name = ""
  if type(wp._embedded) == "table" then
    local authors = wp._embedded["author"] or wp._embedded.author
    if type(authors) == "table" and type(authors[1]) == "table" then
      author_name = authors[1].name or ""
    end
  end

  -- Embedded featured media URL
  local featured_media_url = ""
  if type(wp._embedded) == "table" then
    local media = wp._embedded["wp:featuredmedia"]
    if type(media) == "table" and type(media[1]) == "table" then
      featured_media_url = media[1].source_url or ""
    end
  end

  -- Build categories and tags arrays
  local categories = {}
  if type(wp.categories) == "table" then
    for _, cid in ipairs(wp.categories) do
      categories[#categories + 1] = safe_int(cid, 0)
    end
  end

  local tags = {}
  if type(wp.tags) == "table" then
    for _, tid in ipairs(wp.tags) do
      tags[#tags + 1] = safe_int(tid, 0)
    end
  end

  -- Serialize extension metadata
  local meta_json = "{}"
  if type(wp.meta) == "table" and sn.json and sn.json.enc then
    local ok, encoded = pcall(sn.json.enc, wp.meta)
    if ok and encoded then
      meta_json = encoded
    end
  end

  local row = {
    id                 = safe_int(wp.id, 0),
    post_type          = post_type or wp.type or "post",
    slug               = wp.slug or "",
    title              = rendered(wp.title),
    content            = rendered(wp.content),
    excerpt            = rendered(wp.excerpt),
    status             = wp.status or "",
    author_id          = safe_int(wp.author, 0),
    author_name        = author_name,
    date_gmt           = wp.date_gmt or "",
    modified_gmt       = wp.modified_gmt or "",
    featured_media_id  = safe_int(wp.featured_media, 0),
    featured_media_url = featured_media_url,
    parent_id          = safe_int(wp.parent, 0),
    menu_order         = safe_int(wp.menu_order, 0),
    meta_json          = meta_json,
    categories         = categories,
    tags               = tags,
  }

  row.content_hash = sn.md.wp_normalize.content_hash(row)

  return row
end

--- Normalize a WordPress REST API post response.
function sn.md.wp_normalize.post(wp_post)
  return normalize_post_or_page(wp_post, "post")
end

--- Normalize a WordPress REST API page response.
function sn.md.wp_normalize.page(wp_page)
  return normalize_post_or_page(wp_page, "page")
end

-- ---------------------------------------------------------------------------
-- Taxonomy normalization
-- ---------------------------------------------------------------------------

--- Normalize a WordPress category object.
function sn.md.wp_normalize.category(wp_cat)
  local safe_int = sn.md.wp_normalize.safe_int
  return {
    id          = safe_int(wp_cat.id, 0),
    taxonomy    = "category",
    slug        = wp_cat.slug or "",
    name        = wp_cat.name or "",
    description = wp_cat.description or "",
    parent_id   = safe_int(wp_cat.parent, 0),
    count       = safe_int(wp_cat.count, 0),
  }
end

--- Normalize a WordPress tag object.
function sn.md.wp_normalize.tag(wp_tag)
  local safe_int = sn.md.wp_normalize.safe_int
  return {
    id          = safe_int(wp_tag.id, 0),
    taxonomy    = "tag",
    slug        = wp_tag.slug or "",
    name        = wp_tag.name or "",
    description = wp_tag.description or "",
    parent_id   = 0,
    count       = safe_int(wp_tag.count, 0),
  }
end

-- ---------------------------------------------------------------------------
-- Media normalization
-- ---------------------------------------------------------------------------

--- Normalize a WordPress media object.
function sn.md.wp_normalize.media(wp_media)
  local rendered = sn.md.wp_normalize.rendered
  local safe_int = sn.md.wp_normalize.safe_int

  local width  = 0
  local height = 0
  if type(wp_media.media_details) == "table" then
    width  = safe_int(wp_media.media_details.width, 0)
    height = safe_int(wp_media.media_details.height, 0)
  end

  return {
    id         = safe_int(wp_media.id, 0),
    slug       = wp_media.slug or "",
    title      = rendered(wp_media.title),
    alt_text   = wp_media.alt_text or "",
    caption    = rendered(wp_media.caption),
    mime_type  = wp_media.mime_type or "",
    source_url = wp_media.source_url or "",
    public_url = "",
    width      = width,
    height     = height,
  }
end

-- ---------------------------------------------------------------------------
-- Event normalization
-- ---------------------------------------------------------------------------

--- Normalize a mu-plugin event payload to consistent field names.
function sn.md.wp_normalize.event(wp_event)
  if type(wp_event) ~= "table" then
    return { action = "", post_id = 0, post_type = "", timestamp = "" }
  end

  local safe_int = sn.md.wp_normalize.safe_int

  return {
    action    = wp_event.action    or wp_event.hook or "",
    post_id   = safe_int(wp_event.post_id or wp_event.object_id, 0),
    post_type = wp_event.post_type or wp_event.object_type or "",
    status    = wp_event.status    or wp_event.post_status or "",
    timestamp = wp_event.timestamp or wp_event.date or "",
    source    = wp_event.source    or "mu-plugin",
    payload   = wp_event.payload   or wp_event.data or {},
  }
end
