if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.wp_repo = sn.md.wp_repo or {}

-- Schema bootstrap: creates all tables and indexes inside a transaction.
function sn.md.wp_repo.bootstrap()
  sn.db.transaction(function()
    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS wp_content (
        id INTEGER PRIMARY KEY,
        post_type TEXT NOT NULL,
        slug TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL DEFAULT '',
        content TEXT NOT NULL DEFAULT '',
        excerpt TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'publish',
        author_id INTEGER DEFAULT 0,
        author_name TEXT DEFAULT '',
        date_gmt TEXT NOT NULL DEFAULT '',
        modified_gmt TEXT NOT NULL DEFAULT '',
        featured_media_id INTEGER DEFAULT 0,
        featured_media_url TEXT DEFAULT '',
        parent_id INTEGER DEFAULT 0,
        menu_order INTEGER DEFAULT 0,
        meta_json TEXT DEFAULT '{}',
        content_hash TEXT DEFAULT '',
        synced_at TEXT NOT NULL DEFAULT ''
      )
    ]])

    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS wp_taxonomy (
        id INTEGER PRIMARY KEY,
        taxonomy TEXT NOT NULL,
        slug TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL DEFAULT '',
        description TEXT DEFAULT '',
        parent_id INTEGER DEFAULT 0,
        count INTEGER DEFAULT 0,
        synced_at TEXT NOT NULL DEFAULT ''
      )
    ]])

    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS wp_content_taxonomy (
        content_id INTEGER NOT NULL,
        taxonomy_id INTEGER NOT NULL,
        taxonomy TEXT NOT NULL,
        PRIMARY KEY (content_id, taxonomy_id)
      )
    ]])

    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS wp_media (
        id INTEGER PRIMARY KEY,
        slug TEXT DEFAULT '',
        title TEXT DEFAULT '',
        alt_text TEXT DEFAULT '',
        caption TEXT DEFAULT '',
        mime_type TEXT DEFAULT '',
        source_url TEXT DEFAULT '',
        public_url TEXT DEFAULT '',
        width INTEGER DEFAULT 0,
        height INTEGER DEFAULT 0,
        synced_at TEXT NOT NULL DEFAULT ''
      )
    ]])

    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS wp_slug_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        content_id INTEGER NOT NULL,
        old_slug TEXT NOT NULL,
        new_slug TEXT NOT NULL,
        changed_at TEXT NOT NULL
      )
    ]])

    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS wp_sync_checkpoint (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ]])

    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS wp_processed_events (
        event_id TEXT PRIMARY KEY,
        seq INTEGER DEFAULT 0,
        processed_at TEXT NOT NULL
      )
    ]])

    -- Indexes
    sn.db.exec([[CREATE INDEX IF NOT EXISTS idx_wp_content_type_status ON wp_content (post_type, status)]])
    sn.db.exec([[CREATE INDEX IF NOT EXISTS idx_wp_content_slug ON wp_content (slug)]])
    sn.db.exec([[CREATE INDEX IF NOT EXISTS idx_wp_content_modified ON wp_content (modified_gmt)]])
    sn.db.exec([[CREATE INDEX IF NOT EXISTS idx_wp_taxonomy_type_slug ON wp_taxonomy (taxonomy, slug)]])
    sn.db.exec([[CREATE INDEX IF NOT EXISTS idx_wp_slug_history_old ON wp_slug_history (old_slug)]])
  end)
end

-- Upsert content with idempotency via content_hash.
-- Returns {changed=bool, action="inserted"|"updated"|"skipped"}
function sn.md.wp_repo.upsert_content(row)
  local existing = sn.db.query_one("SELECT id, status, content_hash FROM wp_content WHERE id = ?", {row.id})

  if existing then
    if existing.content_hash == row.content_hash and existing.status == (row.status or "publish") then
      return { changed = false, action = "skipped" }
    end

    sn.db.exec([[
      UPDATE wp_content SET
        post_type = ?, slug = ?, title = ?, content = ?, excerpt = ?,
        status = ?, author_id = ?, author_name = ?, date_gmt = ?,
        modified_gmt = ?, featured_media_id = ?, featured_media_url = ?,
        parent_id = ?, menu_order = ?, meta_json = ?, content_hash = ?,
        synced_at = ?
      WHERE id = ?
    ]], {
      row.post_type, row.slug, row.title, row.content, row.excerpt,
      row.status or "publish", row.author_id or 0, row.author_name or "",
      row.date_gmt, row.modified_gmt,
      row.featured_media_id or 0, row.featured_media_url or "",
      row.parent_id or 0, row.menu_order or 0,
      row.meta_json or "{}", row.content_hash,
      sn.time.now(),
      row.id
    })
    return { changed = true, action = "updated" }
  end

  sn.db.exec([[
    INSERT INTO wp_content (
      id, post_type, slug, title, content, excerpt,
      status, author_id, author_name, date_gmt, modified_gmt,
      featured_media_id, featured_media_url, parent_id, menu_order,
      meta_json, content_hash, synced_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  ]], {
    row.id, row.post_type, row.slug, row.title, row.content, row.excerpt,
    row.status or "publish", row.author_id or 0, row.author_name or "",
    row.date_gmt, row.modified_gmt,
    row.featured_media_id or 0, row.featured_media_url or "",
    row.parent_id or 0, row.menu_order or 0,
    row.meta_json or "{}", row.content_hash,
    sn.time.now()
  })
  return { changed = true, action = "inserted" }
end

-- Upsert taxonomy term.
function sn.md.wp_repo.upsert_taxonomy(row)
  local existing = sn.db.query_one("SELECT id FROM wp_taxonomy WHERE id = ?", {row.id})

  if existing then
    sn.db.exec([[
      UPDATE wp_taxonomy SET
        taxonomy = ?, slug = ?, name = ?, description = ?,
        parent_id = ?, count = ?, synced_at = ?
      WHERE id = ?
    ]], {
      row.taxonomy, row.slug, row.name, row.description or "",
      row.parent_id or 0, row.count or 0, sn.time.now(),
      row.id
    })
  else
    sn.db.exec([[
      INSERT INTO wp_taxonomy (id, taxonomy, slug, name, description, parent_id, count, synced_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
      row.id, row.taxonomy, row.slug, row.name, row.description or "",
      row.parent_id or 0, row.count or 0, sn.time.now()
    })
  end
end

-- Upsert media attachment.
function sn.md.wp_repo.upsert_media(row)
  local existing = sn.db.query_one("SELECT id FROM wp_media WHERE id = ?", {row.id})

  if existing then
    sn.db.exec([[
      UPDATE wp_media SET
        slug = ?, title = ?, alt_text = ?, caption = ?, mime_type = ?,
        source_url = ?, public_url = ?, width = ?, height = ?, synced_at = ?
      WHERE id = ?
    ]], {
      row.slug or "", row.title or "", row.alt_text or "", row.caption or "",
      row.mime_type or "", row.source_url or "", row.public_url or "",
      row.width or 0, row.height or 0, sn.time.now(),
      row.id
    })
  else
    sn.db.exec([[
      INSERT INTO wp_media (id, slug, title, alt_text, caption, mime_type, source_url, public_url, width, height, synced_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
      row.id, row.slug or "", row.title or "", row.alt_text or "",
      row.caption or "", row.mime_type or "", row.source_url or "",
      row.public_url or "", row.width or 0, row.height or 0, sn.time.now()
    })
  end
end

-- Replace all taxonomy links for a content_id.
function sn.md.wp_repo.set_content_taxonomies(content_id, taxonomy_entries)
  sn.db.transaction(function()
    sn.md.wp_repo.replace_content_taxonomies(content_id, taxonomy_entries)
  end)
end

-- For callers that already own a transaction.
function sn.md.wp_repo.replace_content_taxonomies(content_id, taxonomy_entries)
  sn.db.exec("DELETE FROM wp_content_taxonomy WHERE content_id = ?", {content_id})
  for _, entry in ipairs(taxonomy_entries) do
    sn.db.exec(
      "INSERT INTO wp_content_taxonomy (content_id, taxonomy_id, taxonomy) VALUES (?, ?, ?)", {content_id, entry.id, entry.taxonomy})
  end
end

-- Record a slug change for redirect history.
function sn.md.wp_repo.record_slug_change(content_id, old_slug, new_slug)
  sn.db.exec(
    "INSERT INTO wp_slug_history (content_id, old_slug, new_slug, changed_at) VALUES (?, ?, ?, ?)", {content_id, old_slug, new_slug, sn.time.now()})
end

-- Soft-delete content by setting status to 'deleted'.
function sn.md.wp_repo.delete_content(content_id)
  sn.db.exec(
    "UPDATE wp_content SET status = 'deleted', synced_at = ? WHERE id = ?", {sn.time.now(), content_id})
end

-- Get sync checkpoint value by key.
function sn.md.wp_repo.get_checkpoint(key)
  local row = sn.db.query_one("SELECT value FROM wp_sync_checkpoint WHERE key = ?", {key})
  if row then
    return row.value
  end
  return nil
end

-- Set sync checkpoint value (upsert).
function sn.md.wp_repo.set_checkpoint(key, value)
  sn.db.exec([[
    INSERT INTO wp_sync_checkpoint (key, value, updated_at)
    VALUES (?, ?, ?)
    ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at
  ]], {key, value, sn.time.now()})
end

-- Record a processed event for deduplication.
function sn.md.wp_repo.mark_event_processed(event_id, seq)
  sn.db.exec([[
    INSERT OR IGNORE INTO wp_processed_events (event_id, seq, processed_at)
    VALUES (?, ?, ?)
  ]], {event_id, seq or 0, sn.time.now()})
end

-- Check if an event has already been processed.
function sn.md.wp_repo.is_event_processed(event_id)
  local row = sn.db.query_one("SELECT event_id FROM wp_processed_events WHERE event_id = ?", {event_id})
  return row ~= nil
end

-- Get a single content item by WordPress ID.
function sn.md.wp_repo.get_content(id)
  return sn.db.query_one("SELECT * FROM wp_content WHERE id = ?", {id})
end

-- Get content by post_type and slug.
function sn.md.wp_repo.get_content_by_slug(post_type, slug)
  return sn.db.query_one(
    "SELECT * FROM wp_content WHERE post_type = ? AND slug = ?", {post_type, slug})
end

-- List content with optional filters.
-- opts = {status="publish", limit=20, offset=0}
function sn.md.wp_repo.list_content(post_type, opts)
  opts = opts or {}
  local status = opts.status or "publish"
  local limit = opts.limit or 20
  local offset = opts.offset or 0

  return sn.db.query(
    "SELECT * FROM wp_content WHERE post_type = ? AND status = ? ORDER BY date_gmt DESC LIMIT ? OFFSET ?", {post_type, status, limit, offset})
end

-- Get a single taxonomy term by ID.
function sn.md.wp_repo.get_taxonomy(id)
  return sn.db.query_one("SELECT * FROM wp_taxonomy WHERE id = ?", {id})
end

-- List all taxonomy terms of a given type.
function sn.md.wp_repo.list_taxonomies(taxonomy_type)
  return sn.db.query(
    "SELECT * FROM wp_taxonomy WHERE taxonomy = ? ORDER BY name", {taxonomy_type})
end

-- Get a single media item by ID.
function sn.md.wp_repo.get_media(id)
  return sn.db.query_one("SELECT * FROM wp_media WHERE id = ?", {id})
end

-- Get all taxonomy entries linked to a content item.
function sn.md.wp_repo.get_content_taxonomies(content_id)
  return sn.db.query([[
    SELECT t.* FROM wp_taxonomy t
    INNER JOIN wp_content_taxonomy ct ON ct.taxonomy_id = t.id
    WHERE ct.content_id = ?
    ORDER BY t.taxonomy, t.name
  ]], {content_id})
end

-- Count content items by type and status.
function sn.md.wp_repo.content_count(post_type, status)
  local row = sn.db.query_one(
    "SELECT COUNT(*) as cnt FROM wp_content WHERE post_type = ? AND status = ?", {post_type, status or "publish"})
  if row then
    return row.cnt
  end
  return 0
end
