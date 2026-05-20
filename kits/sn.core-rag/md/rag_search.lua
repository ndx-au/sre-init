-- rag search helpers
-- API: sn.md.rag_search.*

if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.rag_search = {}

function sn.md.rag_search.query(params)
  params = params or {}

  if type(sn.rag) ~= "table" or type(sn.rag.search) ~= "function" then
    return nil, "sn.rag.search is unavailable"
  end

  local query = params.query
  if not query or query == "" then
    return nil, "query is required"
  end

  local response, err = sn.rag.search({
    query = query,
    limit = tonumber(params.limit or 5) or 5,
    tags = params.tags,
    modalities = params.modalities,
    source_refs = params.source_refs,
    source_prefixes = params.source_prefixes,
    updated_after = params.updated_after,
    updated_before = params.updated_before,
    project_scope = params.project_scope,
    agent_scope = params.agent_scope,
  })
  if not response then
    return nil, err
  end

  if params.render_citations ~= false and type(sn.md.rag_citations) == "table" and type(sn.md.rag_citations.render) == "function" then
    response.citation_text = sn.md.rag_citations.render(response.results or {}, {
      heading = params.citation_heading or "Sources",
    })
  end

  return response
end
