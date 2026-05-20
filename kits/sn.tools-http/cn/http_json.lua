if not sn then
  error("sn global not found - connector must be loaded after harness setup")
end

sn.cn = sn.cn or {}
sn.cn.http_json = {}

local function encode_body(body)
  if type(body) == "table" and sn.json and sn.json.enc then
    return sn.json.enc(body)
  end
  return body
end

function sn.cn.http_json.call(params)
  params = params or {}

  if not sn.http then
    return nil, "sn.http is unavailable"
  end
  if not params.url or params.url == "" then
    return nil, "url is required"
  end

  local method = string.upper(params.method or "GET")
  local opts = {
    headers = params.headers or {},
    timeout = params.timeout or 30,
  }
  opts.headers["content-type"] = opts.headers["content-type"] or "application/json"

  if method == "GET" then
    return sn.http.get(params.url, opts)
  end
  if method == "POST" then
    return sn.http.post(params.url, encode_body(params.body or {}), opts)
  end

  return nil, "unsupported method: " .. method
end
