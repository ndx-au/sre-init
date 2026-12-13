-- webhook_ingest.lua — Process HMAC-signed content change webhooks from wp-central.
--
-- Triggered by: webhook POST to /wh/sn-wp-edge/change
-- The mu-plugin sends signed events when content changes in WordPress.
-- This flow verifies the signature, deduplicates, fetches fresh content,
-- updates local state, and invalidates affected caches.

-- The standalone test loader has no trigger constructors.
if webhook then
  triggers = {
    webhook("/sn-wp-edge/change"),
  }
end

-- ---------------------------------------------------------------------------
-- Helpers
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

local function verify_signature(signature, body, secret)
  if not secret or secret == "" then
    ctx.log("warn", "no webhook secret configured")
    return false
  end
  local expected = sn.crypto.hmac_sha256(secret, body)
  return signature == expected
end

-- ---------------------------------------------------------------------------
-- Event processing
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
    -- Set status to trash locally without fetching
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
    -- Fetch the term — we need to know taxonomy type from event payload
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
-- Cache invalidation
-- ---------------------------------------------------------------------------

local function invalidate_for_event(event)
  local paths = {}
  if event.entity_type == "post" then
    paths = {"/", "/" .. (event.slug or "")}
  elseif event.entity_type == "page" then
    paths = {"/" .. (event.slug or "")}
  end
  if #paths > 0 then
    ctx.cache.invalidate_paths(paths)
  end
end

-- ---------------------------------------------------------------------------
-- Main
-- ---------------------------------------------------------------------------

function setup() end

function main(params)
  ensure_modules()

  -- 1. Verify HMAC signature
  local signature = ctx.req.headers["x-sn-signature"] or ""
  local body = ctx.req.body or ""
  local secret = ctx.secret("wp_webhook_secret")

  if not verify_signature(signature, body, secret) then
    ctx.log("warn", "webhook signature verification failed")
    return {ok = false, err = "INVALID_SIGNATURE"}
  end

  -- 2. Parse event payload
  local event = sn.json.dec(body)
  if not event or not event.event_id then
    return {ok = false, err = "INVALID_PAYLOAD"}
  end

  -- 3. Deduplicate
  sn.md.wp_repo.bootstrap()
  if sn.md.wp_repo.is_event_processed(tostring(event.event_id)) then
    return {ok = true, action = "skipped", reason = "duplicate"}
  end

  -- 4. Process based on event type
  local result = process_event(event)

  -- 5. Mark as processed
  sn.md.wp_repo.mark_event_processed(tostring(event.event_id), event.seq or 0)

  -- 6. Update replay cursor
  if event.seq then
    sn.md.wp_repo.set_checkpoint("last_ack_seq", tostring(event.seq))
  end

  -- 7. Invalidate caches if content changed
  if result.changed then
    invalidate_for_event(event)
  end

  -- 8. Emit internal event for other flows
  sentinel.emit("wp.content.changed", {
    event_type  = event.event_type,
    entity_type = event.entity_type,
    entity_id   = event.entity_id,
  })

  return {ok = true, action = result.action, event_id = event.event_id}
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_webhook_ingest = main end
