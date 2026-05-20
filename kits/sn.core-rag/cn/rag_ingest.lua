-- rag_ingest connector
-- API: sn.cn.rag_ingest.call(params)

if not sn then
  error("sn global not found - connector must be loaded after harness setup")
end

sn.cn = sn.cn or {}
sn.cn.rag_ingest = {}

function sn.cn.rag_ingest.call(params)
  params = params or {}

  if type(sn.rag) ~= "table" or type(sn.rag.upsert) ~= "function" then
    return nil, "sn.rag.upsert is unavailable"
  end

  if not params.title or params.title == "" then
    return nil, "title is required"
  end
  if not params.source_ref or params.source_ref == "" then
    return nil, "source_ref is required"
  end
  if not params.content or params.content == "" then
    return nil, "content is required"
  end

  local metadata = params.metadata or {}
  if params.tags and metadata.tags == nil then
    metadata.tags = params.tags
  end

  return sn.rag.upsert({
    document_id = params.document_id,
    title = params.title,
    source_ref = params.source_ref,
    content = params.content,
    metadata = metadata,
  })
end
