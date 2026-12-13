-- reconcile.lua — Scheduled reconciliation to catch missed webhooks.
--
-- Runs on a cron schedule (every 15 minutes). Fetches the event replay
-- feed from the mu-plugin, processes any events that were missed by the
-- webhook handler, and updates the local replay cursor.

-- The standalone test loader has no trigger constructors.
if cron then
  triggers = {
    cron("*/15 * * * *"),
  }
end

-- ---------------------------------------------------------------------------
-- Helpers (shared with webhook_ingest)
-- ---------------------------------------------------------------------------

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
    base_url     = ctx.secret("wp_central_origin") or "http://127.0.0.1:8800",
    username     = ctx.secret("wp_central_username"),
    app_password = ctx.secret("wp_central_app_password"),
  })
end

-- ---------------------------------------------------------------------------
-- Event processing (same logic as webhook_ingest)
-- ---------------------------------------------------------------------------

local function fetch_and_upsert_post(client, post_id, post_type)
  local fetch_fn
  if post_type == "page" then
    fetch_fn = function() return client:fetch_page(post_id) end
  else
    fetch_fn = function() return client:fetch_post(post_id) end
  end

  local result = fetch_fn()
  if not result.ok then
    ctx.log("error", "fetch post failed", "id", post_id, "err", result.err)
    return {changed = false, action = "fetch_failed"}
  end

  local normalize_fn = (post_type == "page") and sn.md.wp_normalize.page or sn.md.wp_normalize.post
  local row = normalize_fn(result.data)
  local upsert = sn.md.wp_repo.upsert_content(row)

  -- Update taxonomy links
  if row.categories and #row.categories > 0 then
    local entries = {}
    for _, cat_id in ipairs(row.categories) do
      entries[#entries + 1] = {id = cat_id, taxonomy = "category"}
    end
    if row.tags and #row.tags > 0 then
      for _, tag_id in ipairs(row.tags) do
        entries[#entries + 1] = {id = tag_id, taxonomy = "post_tag"}
      end
    end
    sn.md.wp_repo.set_content_taxonomies(row.id, entries)
  elseif row.tags and #row.tags > 0 then
    local entries = {}
    for _, tag_id in ipairs(row.tags) do
      entries[#entries + 1] = {id = tag_id, taxonomy = "post_tag"}
    end
    sn.md.wp_repo.set_content_taxonomies(row.id, entries)
  end

  return upsert
end

local function fetch_and_upsert_media(client, media_id)
  local result = client:fetch_media_item(media_id)
  if not result.ok then
    ctx.log("error", "fetch media failed", "id", media_id, "err", result.err)
    return {changed = false, action = "fetch_failed"}
  end

  local row = sn.md.wp_normalize.media(result.data)
  sn.md.wp_repo.upsert_media(row)
  return {changed = true, action = "upserted"}
end

local function process_event(event)
  local etype = event.event_type or ""
  local entity_id = tonumber(event.entity_id) or 0
  local entity_type = event.entity_type or "post"

  if etype == "post_published" or etype == "post_updated" or etype == "post_restored" then
    local client = new_client()
    return fetch_and_upsert_post(client, entity_id, entity_type)

  elseif etype == "post_trashed" then
    sn.db.exec(
      "UPDATE wp_content SET status = 'trash', synced_at = ? WHERE id = ?",
      {sn.time.now(), entity_id}
    )
    return {changed = true, action = "trashed"}

  elseif etype == "post_deleted" then
    sn.md.wp_repo.delete_content(entity_id)
    return {changed = true, action = "deleted"}

  elseif etype == "media_added" or etype == "media_updated" then
    local client = new_client()
    return fetch_and_upsert_media(client, entity_id)

  elseif etype == "media_deleted" then
    ctx.log("info", "media deleted event received", "id", entity_id)
    return {changed = false, action = "logged"}

  elseif etype == "term_updated" then
    local taxonomy_type = event.taxonomy or "category"
    local client = new_client()
    local endpoint = (taxonomy_type == "post_tag") and "tags" or "categories"
    local result = sn.http.get(
      (ctx.secret("wp_central_origin") or "http://127.0.0.1:8800")
        .. "/wp-json/wp/v2/" .. endpoint .. "/" .. tostring(entity_id),
      {headers = {["Accept"] = "application/json"}, timeout = 30}
    )
    if result.status == 200 then
      local data = sn.json.dec(result.body)
      if data then
        local normalize_fn = (taxonomy_type == "post_tag")
          and sn.md.wp_normalize.tag
          or sn.md.wp_normalize.category
        local row = normalize_fn(data)
        sn.md.wp_repo.upsert_taxonomy(row)
        return {changed = true, action = "upserted"}
      end
    end
    ctx.log("warn", "term fetch failed", "id", entity_id, "taxonomy", taxonomy_type)
    return {changed = false, action = "fetch_failed"}

  elseif etype == "term_deleted" then
    ctx.log("info", "term deleted event received", "id", entity_id)
    return {changed = false, action = "logged"}

  else
    ctx.log("warn", "unknown event type", "type", etype)
    return {changed = false, action = "unknown"}
  end
end

-- ---------------------------------------------------------------------------
-- Main
-- ---------------------------------------------------------------------------

function setup() end

function main(params)
  ensure_modules()
  sn.md.wp_repo.bootstrap()

  local client = new_client()

  -- Get current replay cursor
  local last_seq = tonumber(sn.md.wp_repo.get_checkpoint("last_ack_seq") or "0")

  local total_processed = 0
  local total_skipped = 0

  -- Paginate through missed events
  while true do
    local result = client:fetch_events(last_seq, 100)
    if not result.ok then
      ctx.log("error", "reconcile fetch failed", "err", result.err, "since_seq", last_seq)
      break
    end

    local events = result.data and result.data.events or {}
    if #events == 0 then
      break
    end

    for _, event in ipairs(events) do
      if sn.md.wp_repo.is_event_processed(tostring(event.event_id)) then
        total_skipped = total_skipped + 1
      else
        process_event(event)
        sn.md.wp_repo.mark_event_processed(tostring(event.event_id), event.seq or 0)
        total_processed = total_processed + 1
      end
      if event.seq and event.seq > last_seq then
        last_seq = event.seq
      end
    end

    -- Update cursor after each page
    sn.md.wp_repo.set_checkpoint("last_ack_seq", tostring(last_seq))

    if not result.data.has_more then
      break
    end
  end

  sn.md.wp_repo.set_checkpoint("reconcile_last_run", sn.time.now())

  if total_processed > 0 then
    ctx.log("info", "reconcile completed", "processed", total_processed, "skipped", total_skipped)
  end

  return {
    ok = true,
    processed = total_processed,
    skipped = total_skipped,
    last_seq = last_seq,
  }
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_reconcile = main end
