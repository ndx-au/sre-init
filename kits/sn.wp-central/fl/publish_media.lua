-- publish_media.lua — Publish WordPress media to shared public storage.
--
-- Downloads media from the WordPress instance and publishes to the
-- configured storage point using immutable content-addressed keys.
-- Uses if_absent conditional writes for safe concurrent publication.
--
-- Key format: wp/{site_id}/media/{attachment_id}/{content_hash}.{ext}

local function ensure_deps()
  if not sn or not sn.st then
    error("sn.st storage API not available")
  end
end

local function get_storage_ref()
  local ref = ctx.secret("wp_media_storage_point") or ""
  if ref == "" then
    error("wp_media_storage_point secret not configured — set to storage point stub or ID")
  end
  return ref
end

local function get_site_id()
  return ctx.secret("wp_site_id") or "default"
end

local function file_extension(mime_type, url)
  -- Try mime type first
  local mime_map = {
    ["image/jpeg"] = "jpg",
    ["image/png"] = "png",
    ["image/gif"] = "gif",
    ["image/webp"] = "webp",
    ["image/svg+xml"] = "svg",
    ["application/pdf"] = "pdf",
    ["video/mp4"] = "mp4",
    ["audio/mpeg"] = "mp3",
  }
  if mime_type and mime_map[mime_type] then
    return mime_map[mime_type]
  end
  -- Fall back to URL extension
  if url then
    local ext = url:match("%.([%w]+)$")
    if ext then return ext:lower() end
  end
  return "bin"
end

local function content_hash(data)
  -- Use HMAC with a fixed key as a content fingerprint
  return sn.crypto.hmac_sha256("sn-wp-media-hash", data)
end

local function build_object_key(site_id, attachment_id, hash, ext)
  return string.format("wp/%s/media/%d/%s.%s", site_id, attachment_id, hash, ext)
end

-- Base64 encoder (sandbox has no ffi/os libs)
local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function base64_encode(data)
  return ((data:gsub(".", function(x)
    local r, b = "", x:byte()
    for i = 8, 1, -1 do
      r = r .. (b % 2 ^ i - b % 2 ^ (i - 1) > 0 and "1" or "0")
    end
    return r
  end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(x)
    if #x < 6 then return "" end
    local c = 0
    for i = 1, 6 do c = c + (x:sub(i, i) == "1" and 2 ^ (6 - i) or 0) end
    return b64chars:sub(c + 1, c + 1)
  end) .. ({ "", "==", "=" })[#data % 3 + 1])
end

local function download_media(source_url, username, app_password)
  local headers = {["Accept"] = "*/*"}

  if username and app_password and username ~= "" then
    headers["Authorization"] = "Basic " .. base64_encode(username .. ":" .. app_password)
  end

  local resp = sn.http.get(source_url, {headers = headers, timeout = 60})
  if resp.status ~= 200 then
    return nil, "download failed: HTTP " .. tostring(resp.status)
  end
  return resp.body, nil
end

function setup() end

function main(params)
  ensure_deps()

  local attachment_id = tonumber(params.attachment_id or params.id or 0)
  if attachment_id == 0 then
    return {ok = false, err = "MISSING_ID", msg = "attachment_id required"}
  end

  local source_url = params.source_url or ""
  local mime_type = params.mime_type or ""

  if source_url == "" then
    return {ok = false, err = "MISSING_URL", msg = "source_url required"}
  end

  local ref = get_storage_ref()
  local site_id = get_site_id()
  local ext = file_extension(mime_type, source_url)

  -- Download the asset from WordPress
  ctx.log("info", "downloading media", "attachment_id", attachment_id, "url", source_url)
  local username = ctx.secret("wp_central_username") or ""
  local app_password = ctx.secret("wp_central_app_password") or ""
  local data, err = download_media(source_url, username, app_password)
  if not data then
    return {ok = false, err = "DOWNLOAD_FAILED", msg = err}
  end

  -- Compute content-addressed key
  local hash = content_hash(data)
  local key = build_object_key(site_id, attachment_id, hash, ext)

  -- Publish with conditional write (safe for concurrent publication)
  ctx.log("info", "publishing media", "key", key, "size", #data)
  local result = sn.st.put(ref, key, data, {
    content_type = mime_type,
    cache_control = "public, max-age=31536000, immutable",
    if_absent = true,
  })

  if not result then
    return {ok = false, err = "PUBLISH_FAILED", msg = "sn.st.put returned nil"}
  end

  -- Resolve public URL
  local public_url = sn.st.resolve(ref, key)

  ctx.log("info", "media published",
    "attachment_id", attachment_id,
    "key", key,
    "existed", result.existed or false,
    "public_url", public_url or "")

  return {
    ok = true,
    attachment_id = attachment_id,
    key = key,
    public_url = public_url or "",
    existed = result.existed or false,
    created = result.created or false,
    size = #data,
  }
end

function cleanup() end

function failed(err)
  error(err)
end

local media = {
  setup = setup,
  main = main,
  cleanup = cleanup,
  failed = failed,
  -- Exposed for testing
  _file_extension = file_extension,
  _build_object_key = build_object_key,
  _content_hash = content_hash,
}

-- Test discovery evaluates sibling flows before their test files.
if sn.test then wp_publish_media = media end
return media
