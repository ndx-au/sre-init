-- Persona template helpers
-- API: sn.md.persona_templates.*

if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.persona_templates = {}

local function list_to_lines(items, prefix)
  if type(items) ~= "table" or #items == 0 then
    return ""
  end

  local lines = {}
  for i = 1, #items do
    lines[#lines + 1] = prefix .. " " .. tostring(items[i])
  end
  return table.concat(lines, "\n")
end

function sn.md.persona_templates.compose(params)
  params = params or {}

  local name = params.name or "Operations Agent"
  local mission = params.mission or "Resolve the task accurately and keep operators informed."
  local tone = params.tone or "direct, calm, and explicit"
  local goals = list_to_lines(params.goals, "-")
  local guardrails = list_to_lines(params.guardrails, "-")

  local sections = {
    "You are " .. name .. ".",
    "Mission: " .. mission,
    "Tone: " .. tone,
  }

  if goals ~= "" then
    sections[#sections + 1] = "Goals:\n" .. goals
  end
  if guardrails ~= "" then
    sections[#sections + 1] = "Guardrails:\n" .. guardrails
  end

  return table.concat(sections, "\n\n")
end
