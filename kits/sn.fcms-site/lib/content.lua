-- Pure Lua helpers for normalizing and validating contact form submissions.
local M = {}

local function trim(s)
  if type(s) ~= "string" then
    return ""
  end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

function M.normalize_contact(input)
  local data = type(input) == "table" and input or {}
  return {
    name = trim(data.name),
    email = string.lower(trim(data.email)),
    message = trim(data.message),
  }
end

function M.validate_contact(entry)
  if type(entry) ~= "table" then
    return false, "invalid_payload"
  end
  if entry.name == "" then
    return false, "missing_name"
  end
  if entry.email == "" or not string.find(entry.email, "@", 1, true) then
    return false, "invalid_email"
  end
  if entry.message == "" then
    return false, "missing_message"
  end
  return true, nil
end

return M
