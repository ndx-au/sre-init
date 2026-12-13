if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.wp_client = sn.md.wp_client or {}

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

-- Expose for testing
sn.md.wp_client._base64_encode = base64_encode

-- Build query string from params table
local function build_query(params)
  if not params then return "" end
  local parts = {}
  for k, v in pairs(params) do
    if v ~= nil then
      parts[#parts + 1] = k .. "=" .. tostring(v)
    end
  end
  if #parts == 0 then return "" end
  table.sort(parts)
  return "?" .. table.concat(parts, "&")
end

-- Authenticated GET request
local function api_get(self, path, query_params)
  local url = self.base_url .. path .. build_query(query_params)

  local resp = sn.http.get(url, {
    headers = {
      ["Authorization"] = self.auth_header,
      ["Accept"] = "application/json",
    },
    timeout = 30,
  })

  if resp.status ~= 200 then
    return {
      ok = false,
      err = "HTTP " .. tostring(resp.status),
      status = resp.status,
      body = resp.body,
    }
  end

  local data = sn.json.dec(resp.body)
  if not data then
    return { ok = false, err = "JSON decode failed" }
  end

  -- Extract WP pagination headers when present
  local total = resp.headers and resp.headers["X-WP-Total"]
  local total_pages = resp.headers and resp.headers["X-WP-TotalPages"]

  return {
    ok = true,
    data = data,
    total = total and tonumber(total) or nil,
    total_pages = total_pages and tonumber(total_pages) or nil,
  }
end

-- Paginated collection fetch helper
local function fetch_collection(self, endpoint, opts)
  opts = opts or {}
  local params = {
    page = opts.page or 1,
    per_page = opts.per_page or 100,
  }
  if opts.status then params.status = opts.status end
  if opts.after then params.after = opts.after end

  return api_get(self, endpoint, params)
end

-- Client constructor
function sn.md.wp_client.new(opts)
  opts = opts or {}
  local self = {}

  self.base_url = opts.base_url or ""
  self.auth_header = "Basic " .. base64_encode(
    (opts.username or "") .. ":" .. (opts.app_password or "")
  )

  -- Paginated collection endpoints

  function self:fetch_posts(o)
    return fetch_collection(self, "/wp-json/wp/v2/posts", o)
  end

  function self:fetch_pages(o)
    return fetch_collection(self, "/wp-json/wp/v2/pages", o)
  end

  function self:fetch_categories(o)
    return fetch_collection(self, "/wp-json/wp/v2/categories", o)
  end

  function self:fetch_tags(o)
    return fetch_collection(self, "/wp-json/wp/v2/tags", o)
  end

  function self:fetch_media(o)
    return fetch_collection(self, "/wp-json/wp/v2/media", o)
  end

  -- Single item endpoints

  function self:fetch_post(id)
    return api_get(self, "/wp-json/wp/v2/posts/" .. tostring(id))
  end

  function self:fetch_page(id)
    return api_get(self, "/wp-json/wp/v2/pages/" .. tostring(id))
  end

  function self:fetch_term(id, tag)
    local collection = tag and "tags" or "categories"
    return api_get(self, "/wp-json/wp/v2/" .. collection .. "/" .. tostring(id))
  end

  function self:fetch_media_item(id)
    return api_get(self, "/wp-json/wp/v2/media/" .. tostring(id))
  end

  -- Preview: fetch latest autosave, fall back to draft with edit context
  function self:fetch_preview(post_id)
    local pid = tostring(post_id)

    -- Try autosaves first
    local res = api_get(self, "/wp-json/wp/v2/posts/" .. pid .. "/autosaves", {
      per_page = 1,
    })

    if res.ok and res.data and #res.data > 0 then
      return { ok = true, data = res.data[1], source = "autosave" }
    end

    -- Fall back to the post itself in edit context
    local post_res = api_get(self, "/wp-json/wp/v2/posts/" .. pid, {
      context = "edit",
    })

    if not post_res.ok then
      return post_res
    end

    return { ok = true, data = post_res.data, source = "draft" }
  end

  -- Custom sn-wp mu-plugin events endpoint
  function self:fetch_events(since_seq, limit)
    return api_get(self, "/wp-json/sn-wp/v1/events", {
      since_seq = since_seq or 0,
      limit = limit or 100,
    })
  end

  -- Health check against sn-wp mu-plugin status endpoint
  function self:status()
    return api_get(self, "/wp-json/sn-wp/v1/status")
  end

  return self
end
