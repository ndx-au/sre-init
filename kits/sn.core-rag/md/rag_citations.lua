-- rag citation helpers
-- API: sn.md.rag_citations.*

if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.rag_citations = {}

local function citation_modality(item)
  if type(item) ~= "table" then
    return nil
  end
  if type(item.modality) == "string" and item.modality ~= "" then
    return item.modality
  end
  if type(item.metadata) == "table" and type(item.metadata.modality) == "string" and item.metadata.modality ~= "" then
    return item.metadata.modality
  end
  return nil
end

function sn.md.rag_citations.render(items, opts)
  items = items or {}
  opts = opts or {}

  local lines = {}
  for i = 1, #items do
    local item = items[i]
    local label = item.title or item.source_ref or ("result-" .. tostring(i))
    local modality = citation_modality(item)
    if modality then
      label = label .. " (" .. modality .. ")"
    end
    local location = item.citation or item.source_ref or "unknown-source"
    lines[#lines + 1] = tostring(i) .. ". " .. label .. " [" .. location .. "]"
  end

  if opts.heading and opts.heading ~= "" then
    table.insert(lines, 1, opts.heading)
  end

  return table.concat(lines, "\n")
end
