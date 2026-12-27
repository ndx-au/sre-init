local health = require("health")

return function(ctx)
  local input = (ctx and ctx.input) or {}
  local url = input.url or "https://status.example.com/health"

  local opts = {}
  if input.secret_name and input.secret_name ~= "" then
    opts.auth = sn.secret.ref(input.secret_name)
  end

  local resp = sn.http.get(url, opts)
  local record = health.build_record(url, resp.status)

  sn.db.exec([[
    CREATE TABLE IF NOT EXISTS health_checks (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      url TEXT NOT NULL,
      status INTEGER NOT NULL,
      state TEXT NOT NULL
    )
  ]])

  sn.db.exec(
    "INSERT INTO health_checks (url, status, state) VALUES (?, ?, ?)",
    record.url,
    record.status,
    record.state
  )

  if not record.healthy then
    sn.log.warn("health check degraded", { url = record.url, status = record.status })
    sn.event.emit("kf.sn.ops-starter.health_degraded", {
      url = record.url,
      status = record.status,
      state = record.state,
    })
  else
    sn.log.info("health check ok", { url = record.url, status = record.status })
  end

  return {
    ok = record.healthy,
    url = record.url,
    status = record.status,
    state = record.state,
  }
end
