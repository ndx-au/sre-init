-- ---------------------------------------------------------------------------
-- Fixtures
-- ---------------------------------------------------------------------------

local function wp_post_fixture()
  return {
    id = 42,
    slug = "hello-world",
    status = "publish",
    type = "post",
    title = { rendered = "Hello World" },
    content = { rendered = "<p>Content here</p>" },
    excerpt = { rendered = "<p>Excerpt</p>" },
    author = 1,
    date_gmt = "2026-03-10T12:00:00",
    modified_gmt = "2026-03-15T08:30:00",
    featured_media = 10,
    parent = 0,
    menu_order = 0,
    categories = { 1, 3 },
    tags = { 5, 7 },
    _embedded = {
      author = { { name = "Admin" } },
      ["wp:featuredmedia"] = { { source_url = "http://example.com/image.jpg" } },
    },
  }
end

local function wp_page_fixture()
  local p = wp_post_fixture()
  p.type = "page"
  p.parent = 5
  p.menu_order = 3
  p.categories = nil
  p.tags = nil
  return p
end

local function wp_category_fixture()
  return { id = 1, slug = "tech", name = "Technology", description = "Tech posts", parent = 0, count = 15 }
end

local function wp_tag_fixture()
  return { id = 5, slug = "lua", name = "Lua", description = "Lua language", parent = 2, count = 8 }
end

local function wp_media_fixture()
  return {
    id = 10,
    slug = "photo-1",
    title = { rendered = "Photo 1" },
    alt_text = "A nice photo",
    caption = { rendered = "<p>Caption</p>" },
    mime_type = "image/jpeg",
    source_url = "http://wp.internal/wp-content/uploads/2026/03/photo.jpg",
    media_details = { width = 1920, height = 1080 },
  }
end

-- ---------------------------------------------------------------------------
-- Helper tests
-- ---------------------------------------------------------------------------

function test_rendered_extracts_value()
  local r = sn.md.wp_normalize.rendered
  sn.test.eq(r({ rendered = "Hello" }), "Hello")
end

function test_rendered_nil_returns_empty()
  local r = sn.md.wp_normalize.rendered
  sn.test.eq(r(nil), "")
  sn.test.eq(r({}), "")
  sn.test.eq(r("plain string"), "")
end

function test_safe_int_coerces_number()
  local si = sn.md.wp_normalize.safe_int
  sn.test.eq(si(42, 0), 42)
  sn.test.eq(si("7", 0), 7)
end

function test_safe_int_returns_default()
  local si = sn.md.wp_normalize.safe_int
  sn.test.eq(si(nil, 99), 99)
  sn.test.eq(si("abc", 5), 5)
  sn.test.eq(si(nil), 0)
end

-- ---------------------------------------------------------------------------
-- Post normalization
-- ---------------------------------------------------------------------------

function test_post_normalization_extracts_rendered_fields()
  local row = sn.md.wp_normalize.post(wp_post_fixture())

  sn.test.eq(row.title, "Hello World")
  sn.test.eq(row.content, "<p>Content here</p>")
  sn.test.eq(row.excerpt, "<p>Excerpt</p>")
end

function test_post_normalization_sets_post_type()
  local row = sn.md.wp_normalize.post(wp_post_fixture())
  sn.test.eq(row.post_type, "post")
end

function test_post_normalization_scalar_fields()
  local row = sn.md.wp_normalize.post(wp_post_fixture())

  sn.test.eq(row.id, 42)
  sn.test.eq(row.slug, "hello-world")
  sn.test.eq(row.status, "publish")
  sn.test.eq(row.author_id, 1)
  sn.test.eq(row.date_gmt, "2026-03-10T12:00:00")
  sn.test.eq(row.modified_gmt, "2026-03-15T08:30:00")
  sn.test.eq(row.featured_media_id, 10)
  sn.test.eq(row.parent_id, 0)
  sn.test.eq(row.menu_order, 0)
end

function test_post_normalization_embedded_author()
  local row = sn.md.wp_normalize.post(wp_post_fixture())
  sn.test.eq(row.author_name, "Admin")
end

function test_post_normalization_embedded_featured_media()
  local row = sn.md.wp_normalize.post(wp_post_fixture())
  sn.test.eq(row.featured_media_url, "http://example.com/image.jpg")
end

function test_post_normalization_taxonomy_arrays()
  local row = sn.md.wp_normalize.post(wp_post_fixture())

  sn.test.eq(#row.categories, 2)
  sn.test.eq(row.categories[1], 1)
  sn.test.eq(row.categories[2], 3)
  sn.test.eq(#row.tags, 2)
  sn.test.eq(row.tags[1], 5)
  sn.test.eq(row.tags[2], 7)
end

function test_post_normalization_content_hash_present()
  local row = sn.md.wp_normalize.post(wp_post_fixture())
  sn.test.neq(row.content_hash, nil)
  sn.test.neq(row.content_hash, "")
end

-- ---------------------------------------------------------------------------
-- Page normalization
-- ---------------------------------------------------------------------------

function test_page_normalization_sets_post_type()
  local row = sn.md.wp_normalize.page(wp_page_fixture())
  sn.test.eq(row.post_type, "page")
end

function test_page_normalization_parent_and_menu_order()
  local row = sn.md.wp_normalize.page(wp_page_fixture())
  sn.test.eq(row.parent_id, 5)
  sn.test.eq(row.menu_order, 3)
end

function test_page_normalization_empty_taxonomies()
  local row = sn.md.wp_normalize.page(wp_page_fixture())
  sn.test.eq(#row.categories, 0)
  sn.test.eq(#row.tags, 0)
end

-- ---------------------------------------------------------------------------
-- Content hash
-- ---------------------------------------------------------------------------

function test_content_hash_deterministic()
  local row = sn.md.wp_normalize.post(wp_post_fixture())
  local hash1 = row.content_hash
  local row2 = sn.md.wp_normalize.post(wp_post_fixture())
  local hash2 = row2.content_hash
  sn.test.eq(hash1, hash2)
end

function test_content_hash_changes_when_title_changes()
  local wp = wp_post_fixture()
  local row1 = sn.md.wp_normalize.post(wp)

  wp.title = { rendered = "Changed Title" }
  local row2 = sn.md.wp_normalize.post(wp)

  sn.test.neq(row1.content_hash, row2.content_hash)
end

function test_content_hash_changes_when_content_changes()
  local wp = wp_post_fixture()
  local row1 = sn.md.wp_normalize.post(wp)

  wp.content = { rendered = "<p>Updated</p>" }
  local row2 = sn.md.wp_normalize.post(wp)

  sn.test.neq(row1.content_hash, row2.content_hash)
end

function test_content_hash_changes_when_status_changes()
  local wp = wp_post_fixture()
  local row1 = sn.md.wp_normalize.post(wp)

  wp.status = "draft"
  local row2 = sn.md.wp_normalize.post(wp)

  sn.test.neq(row1.content_hash, row2.content_hash)
end

-- ---------------------------------------------------------------------------
-- Nil / missing field safety
-- ---------------------------------------------------------------------------

function test_nil_fields_default_safely()
  local row = sn.md.wp_normalize.post({})

  sn.test.eq(row.id, 0)
  sn.test.eq(row.post_type, "post")
  sn.test.eq(row.slug, "")
  sn.test.eq(row.title, "")
  sn.test.eq(row.content, "")
  sn.test.eq(row.excerpt, "")
  sn.test.eq(row.status, "")
  sn.test.eq(row.author_id, 0)
  sn.test.eq(row.author_name, "")
  sn.test.eq(row.date_gmt, "")
  sn.test.eq(row.modified_gmt, "")
  sn.test.eq(row.featured_media_id, 0)
  sn.test.eq(row.featured_media_url, "")
  sn.test.eq(row.parent_id, 0)
  sn.test.eq(row.menu_order, 0)
  sn.test.eq(row.meta_json, "{}")
  sn.test.eq(#row.categories, 0)
  sn.test.eq(#row.tags, 0)
end

function test_missing_embedded_defaults_safely()
  local wp = wp_post_fixture()
  wp._embedded = nil
  local row = sn.md.wp_normalize.post(wp)

  sn.test.eq(row.author_name, "")
  sn.test.eq(row.featured_media_url, "")
end

-- ---------------------------------------------------------------------------
-- Category normalization
-- ---------------------------------------------------------------------------

function test_category_normalization()
  local row = sn.md.wp_normalize.category(wp_category_fixture())

  sn.test.eq(row.id, 1)
  sn.test.eq(row.taxonomy, "category")
  sn.test.eq(row.slug, "tech")
  sn.test.eq(row.name, "Technology")
  sn.test.eq(row.description, "Tech posts")
  sn.test.eq(row.parent_id, 0)
  sn.test.eq(row.count, 15)
end

function test_category_nil_fields()
  local row = sn.md.wp_normalize.category({})
  sn.test.eq(row.id, 0)
  sn.test.eq(row.taxonomy, "category")
  sn.test.eq(row.slug, "")
  sn.test.eq(row.name, "")
end

-- ---------------------------------------------------------------------------
-- Tag normalization
-- ---------------------------------------------------------------------------

function test_tag_normalization()
  local row = sn.md.wp_normalize.tag(wp_tag_fixture())

  sn.test.eq(row.id, 5)
  sn.test.eq(row.taxonomy, "tag")
  sn.test.eq(row.slug, "lua")
  sn.test.eq(row.name, "Lua")
  sn.test.eq(row.description, "Lua language")
  sn.test.eq(row.parent_id, 0)
  sn.test.eq(row.count, 8)
end

function test_tag_parent_always_zero()
  local row = sn.md.wp_normalize.tag(wp_tag_fixture())
  sn.test.eq(row.parent_id, 0)
end

-- ---------------------------------------------------------------------------
-- Media normalization
-- ---------------------------------------------------------------------------

function test_media_normalization()
  local row = sn.md.wp_normalize.media(wp_media_fixture())

  sn.test.eq(row.id, 10)
  sn.test.eq(row.slug, "photo-1")
  sn.test.eq(row.title, "Photo 1")
  sn.test.eq(row.alt_text, "A nice photo")
  sn.test.eq(row.caption, "<p>Caption</p>")
  sn.test.eq(row.mime_type, "image/jpeg")
  sn.test.eq(row.source_url, "http://wp.internal/wp-content/uploads/2026/03/photo.jpg")
  sn.test.eq(row.public_url, "")
end

function test_media_extracts_dimensions()
  local row = sn.md.wp_normalize.media(wp_media_fixture())
  sn.test.eq(row.width, 1920)
  sn.test.eq(row.height, 1080)
end

function test_media_missing_dimensions()
  local wp = wp_media_fixture()
  wp.media_details = nil
  local row = sn.md.wp_normalize.media(wp)

  sn.test.eq(row.width, 0)
  sn.test.eq(row.height, 0)
end

function test_media_nil_fields()
  local row = sn.md.wp_normalize.media({})
  sn.test.eq(row.id, 0)
  sn.test.eq(row.slug, "")
  sn.test.eq(row.title, "")
  sn.test.eq(row.alt_text, "")
  sn.test.eq(row.mime_type, "")
  sn.test.eq(row.source_url, "")
  sn.test.eq(row.public_url, "")
  sn.test.eq(row.width, 0)
  sn.test.eq(row.height, 0)
end

-- ---------------------------------------------------------------------------
-- Event normalization
-- ---------------------------------------------------------------------------

function test_event_normalization()
  local ev = sn.md.wp_normalize.event({
    action = "post_updated",
    post_id = 42,
    post_type = "post",
    status = "publish",
    timestamp = "2026-03-15T08:30:00",
  })

  sn.test.eq(ev.action, "post_updated")
  sn.test.eq(ev.post_id, 42)
  sn.test.eq(ev.post_type, "post")
  sn.test.eq(ev.status, "publish")
  sn.test.eq(ev.source, "mu-plugin")
end

function test_event_normalization_nil_input()
  local ev = sn.md.wp_normalize.event(nil)
  sn.test.eq(ev.action, "")
  sn.test.eq(ev.post_id, 0)
  sn.test.eq(ev.post_type, "")
  sn.test.eq(ev.timestamp, "")
end

function test_event_normalization_alternate_field_names()
  local ev = sn.md.wp_normalize.event({
    hook = "save_post",
    object_id = 99,
    object_type = "page",
    post_status = "draft",
    date = "2026-03-16T00:00:00",
  })

  sn.test.eq(ev.action, "save_post")
  sn.test.eq(ev.post_id, 99)
  sn.test.eq(ev.post_type, "page")
  sn.test.eq(ev.status, "draft")
  sn.test.eq(ev.timestamp, "2026-03-16T00:00:00")
end
