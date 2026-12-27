-- Pure Lua helpers for classifying HTTP health checks and building records.
local M = {}

function M.classify(status)
  if type(status) ~= "number" then
    return "degraded"
  end
  if status >= 200 and status < 300 then
    return "healthy"
  end
  return "degraded"
end

function M.build_record(url, status)
  local state = M.classify(status)
  return {
    url = tostring(url or ""),
    status = tonumber(status) or 0,
    state = state,
    healthy = (state == "healthy"),
  }
end

return M
