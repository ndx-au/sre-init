triggers = nil

function setup() end

-- ingest_webhook flow
-- Flow ID: sn-core-rag:ingest_webhook

local function ensure_module(path)
  local ok, err = pcall(require, path)
  if not ok and err ~= nil and type(err) == "string" and string.find(err, "package.loaders", 1, true) ~= nil then
    return true
  end
  return ok
end

local function first_non_empty(...)
  local values = {...}
  for i = 1, #values do
    if values[i] ~= nil and values[i] ~= "" then
      return values[i]
    end
  end
  return nil
end

function main(params)
  if type(sn.cn) ~= "table" or type(sn.cn.rag_ingest) ~= "table" then
    ensure_module("cn/rag_ingest")
  end
  params = params or {}
  local payload = params.payload or {}

  if type(sn.cn) ~= "table" or type(sn.cn.rag_ingest) ~= "table" or type(sn.cn.rag_ingest.call) ~= "function" then
    return nil, "sn.cn.rag_ingest.call is unavailable"
  end

  local result, err = sn.cn.rag_ingest.call({
    document_id = first_non_empty(params.document_id, payload.document_id),
    title = first_non_empty(params.title, payload.title, payload.name),
    source_ref = first_non_empty(params.source_ref, payload.source_ref, payload.path),
    content = first_non_empty(params.content, payload.content, payload.body, payload.text),
    tags = params.tags or payload.tags,
    metadata = params.metadata or payload.metadata,
  })
  if not result then
    return nil, err
  end

  return {
    accepted = true,
    result = result,
  }
end

function cleanup() end

function failed(err)
  error(err)
end
