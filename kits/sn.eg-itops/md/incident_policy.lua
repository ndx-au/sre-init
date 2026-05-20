if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.incident_policy = {}

function sn.md.incident_policy.classify(params)
  params = params or {}
  local text = string.lower(params.text or "")

  if string.find(text, "database", 1, true) or string.find(text, "production", 1, true) then
    return { severity = "sev1", page = true }
  end
  if string.find(text, "latency", 1, true) or string.find(text, "cpu", 1, true) then
    return { severity = "sev2", page = false }
  end
  return { severity = "sev3", page = false }
end
