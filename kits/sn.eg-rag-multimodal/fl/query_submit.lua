triggers = {
  form = {
    stub = "kf.sn.eg-rag-multimodal.query",
  }
}

function setup() end

local function collect_form(ctx)
  if type(ctx) ~= "table" then
    return {}
  end
  if type(ctx.form) == "table" then
    return ctx.form
  end
  if type(ctx.data) == "table" then
    return ctx.data
  end
  return {}
end

local function ensure_string(value, fallback)
  if type(value) == "string" and value ~= "" then
    return value
  end
  return fallback
end

local function split_csv(value)
  if type(value) ~= "string" or value == "" then
    return {}
  end
  local items = {}
  for part in string.gmatch(value, "([^,]+)") do
    local trimmed = string.gsub(part, "^%s*(.-)%s*$", "%1")
    if trimmed ~= "" then
      table.insert(items, string.lower(trimmed))
    end
  end
  return items
end

local function normalize_results(items)
  local rows = {}
  local counts = {}
  for _, item in ipairs(items or {}) do
    local metadata = type(item.metadata) == "table" and item.metadata or {}
    local modality = metadata.modality or item.modality or "text"
    counts[modality] = (counts[modality] or 0) + 1
    table.insert(rows, {
      title = item.title or item.document_id or "Untitled",
      citation = item.citation or item.source_ref or item.document_id or "unknown-source",
      source_ref = item.source_ref,
      content = item.content or "",
      score = item.score or 0,
      modality = modality,
    })
  end
  return rows, counts
end

function run(ctx)
  local form = collect_form(ctx)
  local query = ensure_string(form.query, "show the deployment approval screenshot")
  local modalities = split_csv(form.modalities)
  local source_prefixes = split_csv(form.source_prefixes)
  local limit = tonumber(form.limit or 5) or 5

  if type(sn.md) ~= "table" or type(sn.md.rag_search) ~= "table" or type(sn.md.rag_search.query) ~= "function" then
    error("sn.md.rag_search.query is unavailable")
  end

  local response, err = sn.md.rag_search.query({
    query = query,
    limit = limit,
    modalities = modalities,
    source_prefixes = source_prefixes,
    citation_heading = "Retrieved Sources",
  })
  if not response then
    return {
      ok = false,
      query = query,
      modalities = modalities,
      source_prefixes = source_prefixes,
      error = err,
      results = {},
      result_count = 0,
    }
  end

  local results, counts = normalize_results(response.results)
  return {
    ok = true,
    query = query,
    modalities = modalities,
    source_prefixes = source_prefixes,
    limit = limit,
    summary = response.summary or {},
    citation_text = response.citation_text,
    results = results,
    result_count = #results,
    modality_counts = counts,
  }
end

function cleanup() end

function failed(err)
  error(err)
end

return {
  triggers = triggers,
  setup = setup,
  run = run,
  cleanup = cleanup,
  failed = failed,
}
