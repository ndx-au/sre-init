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
  if type(sn.md) ~= "table" or type(sn.md.intent_router) ~= "table" then
    ensure_module("md/intent_router")
  end
  params = params or {}
  local route = sn.md.intent_router.route({
    text = params.text or params.message or "",
  })

  return {
    accepted = true,
    queue = route.queue,
    confidence = route.confidence,
    trace = {
      supervisor = "sn.supervisor",
      reason = params.reason or "keyword-router",
    },
  }
end

function cleanup() end

function failed(err)
  error(err)
end
