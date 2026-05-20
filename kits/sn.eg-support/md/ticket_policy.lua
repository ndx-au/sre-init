if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.ticket_policy = {}

function sn.md.ticket_policy.classify(params)
  params = params or {}
  local text = string.lower(params.text or "")

  if string.find(text, "outage", 1, true) or string.find(text, "production down", 1, true) then
    return { priority = "p1", escalate = true }
  end
  if string.find(text, "refund", 1, true) or string.find(text, "billing", 1, true) then
    return { priority = "p2", escalate = false }
  end
  return { priority = "p3", escalate = false }
end
