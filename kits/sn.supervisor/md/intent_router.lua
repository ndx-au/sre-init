if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.intent_router = {}

local function contains(text, needle)
  return string.find(string.lower(text or ""), needle, 1, true) ~= nil
end

function sn.md.intent_router.route(params)
  params = params or {}
  local text = params.text or params.message or ""

  if contains(text, "deploy") or contains(text, "incident") or contains(text, "cpu") then
    return { queue = "itops", confidence = 0.92 }
  end
  if contains(text, "refund") or contains(text, "customer") or contains(text, "ticket") then
    return { queue = "support", confidence = 0.91 }
  end
  return { queue = "general", confidence = 0.55 }
end
