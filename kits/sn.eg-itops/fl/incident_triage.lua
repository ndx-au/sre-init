triggers = nil

function setup() end

local function ensure_module(path)
  local ok, err = pcall(require, path)
  if not ok and err ~= nil and type(err) == "string" and string.find(err, "package.loaders", 1, true) ~= nil then
    return true
  end
  return ok
end

function main(params)
  if type(sn.md) ~= "table" or type(sn.md.incident_policy) ~= "table" then
    ensure_module("md/incident_policy")
  end
  params = params or {}
  local text = params.text or params.alert or ""
  local policy = sn.md.incident_policy.classify({ text = text })

  local runbook = nil
  if sn.rag and sn.rag.search then
    local result = sn.rag.search({
      query = text,
      limit = 1,
    })
    if result and result.results and result.results[1] then
      runbook = result.results[1].citation or result.results[1].source_ref
    end
  end

  return {
    severity = policy.severity,
    page = policy.page,
    runbook = runbook,
  }
end

function cleanup() end

function failed(err)
  error(err)
end
