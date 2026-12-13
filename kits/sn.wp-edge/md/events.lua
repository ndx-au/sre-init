-- One ordered writer for both webhooks and scheduled replay.
sn.md.wp_events = {}

-- WordPress serves current state. A permanent deletion can therefore make an
-- earlier update unfetchable. Inspect the feed without advancing its cursor.
local function deleted_later(client, event, id)
  local entity = event.entity_type
  if type(entity) ~= "string" or entity == "" then return false end
  local target = event.event_type:match("^(%a+)_") .. "_deleted"
  local after, upper = tonumber(event.seq), nil
  repeat
    local page = client:fetch_events(after, 100)
    local data = page.ok and page.data
    if not data or data.ok == false or type(data.events) ~= "table" then return false end
    -- Bound lookahead to the first snapshot even if new events arrive.
    upper = upper or tonumber(data.max_seq)
    local start = after
    for _, later in ipairs(data.events) do
      if tonumber(later.seq) ~= after + 1 or not later.event_id then return false end
      after = after + 1
      if upper and after > upper then return false end
      if later.event_type == target and later.entity_type == entity
          and tonumber(later.entity_id) == id
          and tostring(later.event_id) ~= "" and tostring(later.event_id) ~= tostring(event.event_id) then
        return true
      end
    end
    if not data.has_more or after == start or not upper then return false end
  until after >= upper
  return false
end

local function fetch(client, event, id)
  local kind = event.event_type
  local response, normalize
  if kind == "post_published" or kind == "post_updated" or kind == "post_restored" then
    if event.entity_type == "page" then
      response, normalize = client:fetch_page(id), sn.md.wp_normalize.page
    else
      response, normalize = client:fetch_post(id), sn.md.wp_normalize.post
    end
  elseif kind == "media_added" or kind == "media_updated" then
    response, normalize = client:fetch_media_item(id), sn.md.wp_normalize.media
  elseif kind == "term_updated" then
    local tag = (event.taxonomy or event.entity_type) == "post_tag"
    response = client:fetch_term(id, tag)
    normalize = tag and sn.md.wp_normalize.tag or sn.md.wp_normalize.category
  elseif kind == "post_deleted" or kind == "post_trashed"
      or kind == "media_deleted" or kind == "term_deleted" then
    return nil
  else
    error("unknown event type")
  end
  if not response.ok and response.status == 404 and deleted_later(client, event, id) then
    return nil, true
  end
  if not response.ok or type(response.data) ~= "table" or tonumber(response.data.id) ~= id then
    error("entity fetch failed")
  end
  return normalize(response.data)
end

local function write(kind, id, row)
  local repo = sn.md.wp_repo
  if kind == "post_deleted" then
    repo.delete_content(id)
  elseif kind == "post_trashed" then
    sn.db.exec("UPDATE wp_content SET status = 'trash', synced_at = ? WHERE id = ?", {sn.time.now(), id})
  elseif kind == "media_deleted" then
    sn.db.exec("DELETE FROM wp_media WHERE id = ?", {id})
  elseif kind == "term_deleted" then
    sn.db.exec("DELETE FROM wp_content_taxonomy WHERE taxonomy_id = ?", {id})
    sn.db.exec("DELETE FROM wp_taxonomy WHERE id = ?", {id})
  elseif kind == "term_updated" then
    repo.upsert_taxonomy(row)
  elseif kind == "media_added" or kind == "media_updated" then
    repo.upsert_media(row)
  else
    local result = repo.upsert_content(row)
    local entries = {}
    for _, term in ipairs(row.categories) do
      entries[#entries + 1] = {id = term, taxonomy = "category"}
    end
    for _, term in ipairs(row.tags) do
      entries[#entries + 1] = {id = term, taxonomy = "post_tag"}
    end
    repo.replace_content_taxonomies(id, entries)
    return result
  end
  return {changed = true, action = kind}
end

local function received(key, seq)
  local receipt = sn.db.query_one("SELECT seq FROM wp_processed_events WHERE event_id = ?", {key})
  if receipt and tonumber(receipt.seq) ~= seq then error("event ID reused") end
  return receipt ~= nil
end

function sn.md.wp_events.apply(client, event)
  local repo = sn.md.wp_repo
  local seq, id = tonumber(event.seq), tonumber(event.entity_id)
  local key = tostring(event.event_id or "")
  if not seq or seq < 1 or seq % 1 ~= 0 or not id or id < 1 or id % 1 ~= 0 or key == "" then
    error("malformed event")
  end
  local cursor = tonumber(repo.get_checkpoint("last_ack_seq") or "0")
  local result = {changed = false, action = "duplicate"}
  if seq <= cursor then return result end
  if seq ~= cursor + 1 then error("sequence gap") end

  -- Fetch outside the transaction. Check the receipt again inside it in
  -- case a concurrent delivery committed while the request was in flight.
  if not received(key, seq) then
    local row, superseded = fetch(client, event, id)
    sn.db.transaction(function()
      -- Reserve the SQLite writer before reading a receipt. A deferred read
      -- snapshot cannot be promoted after another replay commits (517).
      -- This statement takes the write lock without touching any receipt.
      sn.db.exec("UPDATE wp_processed_events SET seq = seq WHERE 0")
      if received(key, seq) then return end
      if superseded then
        result = {changed = false, action = "superseded"}
      else
        result = write(event.event_type, id, row)
      end
      repo.mark_event_processed(key, seq)
    end)
  end

  -- A crash here leaves a durable receipt. Redelivery only advances the
  -- cursor. A slower concurrent delivery cannot rewind a newer checkpoint.
  sn.db.exec([[
    INSERT INTO wp_sync_checkpoint (key, value, updated_at)
    VALUES ('last_ack_seq', ?, ?)
    ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at
    WHERE CAST(wp_sync_checkpoint.value AS INTEGER) < CAST(excluded.value AS INTEGER)
  ]], {tostring(seq), sn.time.now()})
  return result
end
