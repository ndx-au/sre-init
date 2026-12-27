local M = {}

local function trim(value)
  if type(value) ~= "string" then
    return ""
  end
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

function M.normalize_name(name)
  local cleaned = trim(name)
  if cleaned == "" then
    return "world"
  end
  return cleaned
end

function M.build_greeting(name)
  local target = M.normalize_name(name)
  return "Hello, " .. target .. "!"
end

function M.validate_note(title, body)
  local clean_title = trim(title)
  local clean_body = trim(body)
  if clean_title == "" then
    return nil, "title is required"
  end
  if clean_body == "" then
    return nil, "body is required"
  end
  return {
    title = clean_title,
    body = clean_body,
  }, nil
end

return M
