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

function setup() end

function main(params)
  ensure_modules()
  sn.md.wp_repo.bootstrap()

  local repo = sn.md.wp_repo
  repo.set_checkpoint("reconcile_last_run", sn.time.now())
  local cursor = tonumber(repo.get_checkpoint("last_ack_seq") or "0")
  local processed, skipped = 0, 0

  local function replay()
    local client = new_client()
    while true do
      local result = client:fetch_events(cursor, 100)
      if not result.ok or type(result.data) ~= "table" or type(result.data.events) ~= "table" then
        error("page fetch failed")
      end
      local start = cursor
      for _, event in ipairs(result.data.events) do
        if not sn.md.wp_events then require("md/events") end
        local outcome = sn.md.wp_events.apply(client, event)
        if outcome.action == "duplicate" then
          skipped = skipped + 1
        else
          processed = processed + 1
        end
        cursor = math.max(cursor, tonumber(event.seq))
      end
      if not result.data.has_more then return end
      if cursor == start then error("page did not advance") end
    end
  end

  local ok, err = pcall(replay)
  if not ok then
    local retries = tonumber(repo.get_checkpoint("reconcile_retries") or "0")
    repo.set_checkpoint("reconcile_retries", tostring(retries + 1))
    repo.set_checkpoint("reconcile_failed_seq", tostring(cursor + 1))
    error("reconcile stopped at sequence " .. (cursor + 1) .. ": " .. tostring(err))
  end
  repo.set_checkpoint("reconcile_last_success", sn.time.now())
  repo.set_checkpoint("reconcile_retries", "0")
  repo.set_checkpoint("reconcile_failed_seq", "0")
  return {ok = true, processed = processed, skipped = skipped, last_seq = cursor}
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_reconcile = main end
