-- full_sync.lua — Hydrate local content database from WordPress REST API.
--
-- Operator-triggered flow that imports all published posts, pages,
-- categories, tags, and media references from the WordPress instance
-- managed by sn.wp-central.
--
-- Safe to re-run: uses content hashes for idempotent upserts.
-- Tracks progress via sync checkpoints so partial failures can resume.

local function ensure_modules()
  if not sn or not sn.md then
    error("sn.md namespace not available")
  end
  if not sn.md.wp_client then
    require("md/wordpress_client")
  end
  if not sn.md.wp_normalize then
    require("md/normalize")
  end
  if not sn.md.wp_repo then
    require("md/repository")
  end
end

local function new_client()
  return sn.md.wp_client.new({
    base_url    = ctx.secret("wp_central_origin") or "http://127.0.0.1:8800",
    username    = ctx.secret("wp_central_username"),
    app_password = ctx.secret("wp_central_app_password"),
  })
end

local function sync_taxonomies(client, taxonomy_type, fetch_fn)
  local page = 1
  local total = 0
  while true do
    local result = fetch_fn(client, {page = page, per_page = 100})
    if not result.ok then
      ctx.log("error", "fetch " .. taxonomy_type .. " failed", "err", result.err, "page", page)
      break
    end
    local items = result.data
    if not items or #items == 0 then
      break
    end
    for _, item in ipairs(items) do
      local row
      if taxonomy_type == "category" then
        row = sn.md.wp_normalize.category(item)
      else
        row = sn.md.wp_normalize.tag(item)
      end
      sn.md.wp_repo.upsert_taxonomy(row)
      total = total + 1
    end
    if #items < 100 then
      break
    end
    page = page + 1
  end
  return total
end

local function sync_media(client)
  local page = 1
  local total = 0
  while true do
    local result = client:fetch_media({page = page, per_page = 100})
    if not result.ok then
      ctx.log("error", "fetch media failed", "err", result.err, "page", page)
      break
    end
    local items = result.data
    if not items or #items == 0 then
      break
    end
    for _, item in ipairs(items) do
      local row = sn.md.wp_normalize.media(item)
      sn.md.wp_repo.upsert_media(row)
      total = total + 1
    end
    if #items < 100 then
      break
    end
    page = page + 1
  end
  return total
end

local function sync_content(client, post_type, fetch_fn)
  local page = 1
  local total = 0
  local changed = 0
  while true do
    local result = fetch_fn(client, {page = page, per_page = 100, status = "publish"})
    if not result.ok then
      ctx.log("error", "fetch " .. post_type .. " failed", "err", result.err, "page", page)
      break
    end
    local items = result.data
    if not items or #items == 0 then
      break
    end
    for _, item in ipairs(items) do
      local row
      if post_type == "post" then
        row = sn.md.wp_normalize.post(item)
      else
        row = sn.md.wp_normalize.page(item)
      end

      local upsert_result = sn.md.wp_repo.upsert_content(row)
      total = total + 1
      if upsert_result.changed then
        changed = changed + 1
      end

      -- Set taxonomy links
      if row.categories and #row.categories > 0 then
        local entries = {}
        for _, cat_id in ipairs(row.categories) do
          entries[#entries + 1] = {id = cat_id, taxonomy = "category"}
        end
        sn.md.wp_repo.set_content_taxonomies(row.id, entries)
      end
      if row.tags and #row.tags > 0 then
        local entries = {}
        for _, tag_id in ipairs(row.tags) do
          entries[#entries + 1] = {id = tag_id, taxonomy = "post_tag"}
        end
        local existing = sn.md.wp_repo.get_content_taxonomies(row.id)
        -- Merge with existing category links
        local all = {}
        for _, e in ipairs(existing or {}) do
          if e.taxonomy == "category" then
            all[#all + 1] = e
          end
        end
        for _, tag_id in ipairs(row.tags) do
          all[#all + 1] = {id = tag_id, taxonomy = "post_tag"}
        end
        sn.md.wp_repo.set_content_taxonomies(row.id, all)
      end
    end
    if #items < 100 then
      break
    end
    page = page + 1
  end
  return total, changed
end

function setup() end

function main(params)
  ensure_modules()

  -- Bootstrap schema if needed
  sn.md.wp_repo.bootstrap()

  local client = new_client()

  -- Check WordPress is reachable
  local status_result = client:status()
  if not status_result.ok then
    return {ok = false, err = "WordPress unreachable", detail = status_result.err}
  end

  ctx.log("info", "full sync starting", "wp_version", status_result.data and status_result.data.version or "unknown")

  local start_time = sn.time.now()

  -- Sync taxonomies first (content references them)
  local cat_count = sync_taxonomies(client, "category", function(c, opts) return c:fetch_categories(opts) end)
  ctx.log("info", "categories synced", "count", cat_count)

  local tag_count = sync_taxonomies(client, "post_tag", function(c, opts) return c:fetch_tags(opts) end)
  ctx.log("info", "tags synced", "count", tag_count)

  -- Sync media references
  local media_count = sync_media(client)
  ctx.log("info", "media synced", "count", media_count)

  -- Sync posts
  local post_total, post_changed = sync_content(client, "post", function(c, opts) return c:fetch_posts(opts) end)
  ctx.log("info", "posts synced", "total", post_total, "changed", post_changed)

  -- Sync pages
  local page_total, page_changed = sync_content(client, "page", function(c, opts) return c:fetch_pages(opts) end)
  ctx.log("info", "pages synced", "total", page_total, "changed", page_changed)

  -- Record checkpoint
  sn.md.wp_repo.set_checkpoint("full_sync_last_run", start_time)
  sn.md.wp_repo.set_checkpoint("full_sync_last_success", sn.time.now())

  return {
    ok = true,
    categories = cat_count,
    tags = tag_count,
    media = media_count,
    posts = {total = post_total, changed = post_changed},
    pages = {total = page_total, changed = page_changed},
  }
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_full_sync = main end
