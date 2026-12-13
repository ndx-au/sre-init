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

  sn.md.wp_repo.bootstrap()
  if not sn.md.wp_events then require("md/events") end
  local ok, result = pcall(sn.md.wp_events.apply, new_client(), event)
  if not ok then
    ctx.log("warn", "webhook deferred to ordered replay", "seq", event.seq)
    return {ok = false, err = "REPLAY_REQUIRED"}
  end
  if result.action == "duplicate" then
    return {ok = true, action = "skipped", reason = "duplicate"}
  end

  -- Invalidate caches if content changed
  if result.changed then
    invalidate_for_event(event)
  end

  -- Emit internal event for other flows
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
