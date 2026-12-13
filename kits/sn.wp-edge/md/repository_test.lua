-- The harness runner can share one store across kits. Shadow production
-- tables with connection-local fixtures for this test module.
function before_each()
  local exec = sn.db.exec
  sn.db.exec = function(sql, ...)
    local fixture_sql = sql:gsub("CREATE TABLE IF NOT EXISTS", "CREATE TEMP TABLE IF NOT EXISTS")
    return exec(fixture_sql, ...)
  end
  local ok, err = pcall(sn.md.wp_repo.bootstrap)
  sn.db.exec = exec
  if not ok then error(err) end
end

function test_bootstrap_creates_tables()
  sn.md.wp_repo.bootstrap()

  -- Verify tables exist by querying them (would error if missing)
  local posts = sn.db.query("SELECT COUNT(*) as cnt FROM wp_content")
  sn.test.eq(posts[1].cnt, 0)

  local taxa = sn.db.query("SELECT COUNT(*) as cnt FROM wp_taxonomy")
  sn.test.eq(taxa[1].cnt, 0)

  local media = sn.db.query("SELECT COUNT(*) as cnt FROM wp_media")
  sn.test.eq(media[1].cnt, 0)

  local checkpoints = sn.db.query("SELECT COUNT(*) as cnt FROM wp_sync_checkpoint")
  sn.test.eq(checkpoints[1].cnt, 0)

  local events = sn.db.query("SELECT COUNT(*) as cnt FROM wp_processed_events")
  sn.test.eq(events[1].cnt, 0)

  local slugs = sn.db.query("SELECT COUNT(*) as cnt FROM wp_slug_history")
  sn.test.eq(slugs[1].cnt, 0)

  local joins = sn.db.query("SELECT COUNT(*) as cnt FROM wp_content_taxonomy")
  sn.test.eq(joins[1].cnt, 0)
end

function test_upsert_content_inserts_new()
  sn.md.wp_repo.bootstrap()

  local result = sn.md.wp_repo.upsert_content({
    id = 42,
    post_type = "post",
    slug = "hello-world",
    title = "Hello World",
    content = "<p>Welcome</p>",
    excerpt = "Welcome",
    status = "publish",
    date_gmt = "2026-01-01T00:00:00Z",
    modified_gmt = "2026-01-01T00:00:00Z",
    content_hash = "abc123",
  })

  sn.test.eq(result.changed, true)
  sn.test.eq(result.action, "inserted")

  local row = sn.md.wp_repo.get_content(42)
  sn.test.eq(row.title, "Hello World")
  sn.test.eq(row.slug, "hello-world")
  sn.test.eq(row.post_type, "post")
end

function test_upsert_content_skips_when_hash_matches()
  sn.md.wp_repo.bootstrap()

  sn.md.wp_repo.upsert_content({
    id = 50,
    post_type = "page",
    slug = "about",
    title = "About",
    content = "<p>About us</p>",
    excerpt = "",
    date_gmt = "2026-01-01T00:00:00Z",
    modified_gmt = "2026-01-01T00:00:00Z",
    content_hash = "hash_v1",
  })

  local result = sn.md.wp_repo.upsert_content({
    id = 50,
    post_type = "page",
    slug = "about",
    title = "About",
    content = "<p>About us</p>",
    excerpt = "",
    date_gmt = "2026-01-01T00:00:00Z",
    modified_gmt = "2026-01-01T00:00:00Z",
    content_hash = "hash_v1",
  })

  sn.test.eq(result.changed, false)
  sn.test.eq(result.action, "skipped")
end

function test_upsert_content_updates_when_hash_differs()
  sn.md.wp_repo.bootstrap()

  sn.md.wp_repo.upsert_content({
    id = 60,
    post_type = "post",
    slug = "first-post",
    title = "First Post",
    content = "<p>v1</p>",
    excerpt = "",
    date_gmt = "2026-01-01T00:00:00Z",
    modified_gmt = "2026-01-01T00:00:00Z",
    content_hash = "hash_v1",
  })

  local result = sn.md.wp_repo.upsert_content({
    id = 60,
    post_type = "post",
    slug = "first-post",
    title = "First Post Updated",
    content = "<p>v2</p>",
    excerpt = "",
    date_gmt = "2026-01-01T00:00:00Z",
    modified_gmt = "2026-01-02T00:00:00Z",
    content_hash = "hash_v2",
  })

  sn.test.eq(result.changed, true)
  sn.test.eq(result.action, "updated")

  local row = sn.md.wp_repo.get_content(60)
  sn.test.eq(row.title, "First Post Updated")
  sn.test.eq(row.content_hash, "hash_v2")
end

function test_delete_content_sets_status_deleted()
  sn.md.wp_repo.bootstrap()

  sn.md.wp_repo.upsert_content({
    id = 70,
    post_type = "post",
    slug = "to-delete",
    title = "Delete Me",
    content = "",
    excerpt = "",
    date_gmt = "2026-01-01T00:00:00Z",
    modified_gmt = "2026-01-01T00:00:00Z",
    content_hash = "delhash",
  })

  sn.md.wp_repo.delete_content(70)

  local row = sn.md.wp_repo.get_content(70)
  sn.test.eq(row.status, "deleted")
end

function test_checkpoint_get_set_roundtrip()
  sn.md.wp_repo.bootstrap()

  local val = sn.md.wp_repo.get_checkpoint("last_sync")
  sn.test.eq(val, nil)

  sn.md.wp_repo.set_checkpoint("last_sync", "2026-03-15T10:00:00Z")
  val = sn.md.wp_repo.get_checkpoint("last_sync")
  sn.test.eq(val, "2026-03-15T10:00:00Z")

  -- Overwrite
  sn.md.wp_repo.set_checkpoint("last_sync", "2026-03-16T12:00:00Z")
  val = sn.md.wp_repo.get_checkpoint("last_sync")
  sn.test.eq(val, "2026-03-16T12:00:00Z")
end

function test_event_dedupe()
  sn.md.wp_repo.bootstrap()

  sn.test.eq(sn.md.wp_repo.is_event_processed("evt-001"), false)

  sn.md.wp_repo.mark_event_processed("evt-001", 1)
  sn.test.eq(sn.md.wp_repo.is_event_processed("evt-001"), true)

  -- Marking again should not error (INSERT OR IGNORE)
  sn.md.wp_repo.mark_event_processed("evt-001", 1)
  sn.test.eq(sn.md.wp_repo.is_event_processed("evt-001"), true)
end

function test_taxonomy_and_media_roundtrip()
  local repo = sn.md.wp_repo
  repo.bootstrap()
  local tag = {id = 123, taxonomy = "post_tag", name = "News", slug = "news"}
  repo.upsert_taxonomy(tag)
  tag.name = "Latest"
  repo.upsert_taxonomy(tag)
  sn.test.eq(repo.get_taxonomy(123).name, "Latest")
  sn.test.eq(#repo.list_taxonomies("post_tag"), 1)
  repo.set_content_taxonomies(456, {tag})
  sn.test.eq(repo.get_content_taxonomies(456)[1].name, "Latest")
  repo.set_content_taxonomies(456, {})
  sn.test.eq(#repo.get_content_taxonomies(456), 0)
  repo.upsert_media({id = 789, title = "Original"})
  repo.upsert_media({id = 789, title = "Edited"})
  sn.test.eq(repo.get_media(789).title, "Edited")
end
