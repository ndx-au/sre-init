return function(ctx)
  local input = (ctx and ctx.input) or {}
  local url = tostring(input.url or "")
  local status = tonumber(input.status) or 0
  local state = tostring(input.state or "degraded")
  local payload = sn.json.encode({
    url = url,
    status = status,
    state = state,
  })

  sn.db.exec([[
    CREATE TABLE IF NOT EXISTS health_alerts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      url TEXT NOT NULL,
      status INTEGER NOT NULL,
      state TEXT NOT NULL,
      payload TEXT NOT NULL
    )
  ]])

  sn.db.exec(
    "INSERT INTO health_alerts (url, status, state, payload) VALUES (?, ?, ?, ?)",
    url,
    status,
    state,
    payload
  )

  sn.log.warn("recorded health alert", { url = url, status = status, state = state })

  return {
    recorded = true,
    url = url,
    status = status,
    state = state,
  }
end
