-- preview_fetch.lua — Fetch draft/preview content from WordPress REST API.
--
-- Called when a WordPress editor clicks Preview and is redirected to the
-- Sentinel preview endpoint. Fetches the latest draft or autosave of a
-- post/page and returns it normalized for template rendering.
--
-- This flow does NOT cache results — every call fetches fresh content.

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

  local post_id = tonumber(params.post_id or params.p or 0)
  if post_id == 0 then
    return {ok = false, err = "MISSING_ID", msg = "post_id parameter required"}
  end

  local is_preview = (params.preview == "true" or params.preview == true)

  local client = new_client()

  if is_preview then
    -- Fetch draft/autosave content
    local result = client:fetch_preview(post_id)
    if not result.ok then
      -- Fall back to published version if preview fetch fails
      ctx.log("warn", "preview fetch failed, trying published", "post_id", post_id, "err", result.err)
      local pub_result = client:fetch_post(post_id)
      if not pub_result.ok then
        return {ok = false, err = "FETCH_FAILED", msg = "could not fetch post " .. tostring(post_id)}
      end
      local row = sn.md.wp_normalize.post(pub_result.data)
      row.is_preview = false
      row.preview_notice = "Showing published version — draft preview unavailable."
      return {ok = true, data = row}
    end

    local row = sn.md.wp_normalize.post(result.data)
    row.is_preview = true
    row.preview_notice = "Preview Mode — This content has not been published."
    return {ok = true, data = row}
  else
    -- Fetch published content — try local DB first, fall back to API
    sn.md.wp_repo.bootstrap()
    local local_content = sn.md.wp_repo.get_content(post_id)
    if local_content then
      local_content.is_preview = false
      return {ok = true, data = local_content}
    end

    -- Not in local DB, fetch from API
    local result = client:fetch_post(post_id)
    if not result.ok then
      return {ok = false, err = "NOT_FOUND", msg = "post " .. tostring(post_id) .. " not found"}
    end

    local row = sn.md.wp_normalize.post(result.data)
    row.is_preview = false
    return {ok = true, data = row}
  end
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_preview_fetch = main end
