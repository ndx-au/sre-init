if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.ops_health_monitor = {}

local DEFAULT_TARGETS = {
  {
    name = "Harness Health",
    url = "http://localhost:8085/hl",
    expected_status = 200,
    timeout_seconds = 5,
  },
  {
    name = "Flow Catalog",
    url = "http://localhost:8085/fl",
    expected_status = 200,
    timeout_seconds = 5,
  },
}

local function ensure_indexes()
  local has_targets = sn.db.query_one(
    "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
    { "monitor_targets" }
  )
  local has_runs = sn.db.query_one(
    "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
    { "monitor_runs" }
  )

  if has_targets == nil then
    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS monitor_targets (
        id INTEGER PRIMARY KEY,
        name TEXT,
        url TEXT,
        expected_status INTEGER DEFAULT 200,
        timeout_seconds INTEGER DEFAULT 5,
        enabled BOOLEAN DEFAULT 1,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ]])
  end

  if has_runs == nil then
    sn.db.exec([[
      CREATE TABLE IF NOT EXISTS monitor_runs (
        id INTEGER PRIMARY KEY,
        target_id INTEGER,
        target_name TEXT,
        url TEXT,
        expected_status INTEGER,
        status_code INTEGER,
        ok BOOLEAN,
        error_message TEXT,
        checked_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ]])
  end

  if has_targets ~= nil and has_runs ~= nil then
    return
  end

  sn.db.exec("CREATE INDEX IF NOT EXISTS idx_monitor_targets_enabled ON monitor_targets(enabled)")
  sn.db.exec("CREATE INDEX IF NOT EXISTS idx_monitor_runs_checked_at ON monitor_runs(checked_at DESC)")
  sn.db.exec("CREATE INDEX IF NOT EXISTS idx_monitor_runs_target_id ON monitor_runs(target_id, checked_at DESC)")
end

local function count_targets()
  local row = sn.db.query_one("SELECT COUNT(*) AS total FROM monitor_targets")
  return tonumber(row and row.total or 0) or 0
end

local function is_valid_url(url)
  if type(url) ~= "string" or url == "" then
    return false
  end
  return string.match(url, "^https?://") ~= nil
end

function sn.md.ops_health_monitor.bootstrap()
  ensure_indexes()

  if count_targets() > 0 then
    return { seeded = false, total = count_targets() }
  end

  for _, target in ipairs(DEFAULT_TARGETS) do
    sn.db.exec(
      "INSERT INTO monitor_targets (name, url, expected_status, timeout_seconds, enabled) VALUES (?, ?, ?, ?, 1)",
      { target.name, target.url, target.expected_status, target.timeout_seconds }
    )
  end

  return { seeded = true, total = count_targets() }
end

function sn.md.ops_health_monitor.list_targets()
  sn.md.ops_health_monitor.bootstrap()
  return sn.db.query([[
    SELECT
      t.id,
      t.name,
      t.url,
      t.expected_status,
      t.timeout_seconds,
      t.enabled,
      (
        SELECT r.ok
        FROM monitor_runs r
        WHERE r.target_id = t.id
        ORDER BY r.checked_at DESC, r.id DESC
        LIMIT 1
      ) AS last_ok,
      (
        SELECT r.status_code
        FROM monitor_runs r
        WHERE r.target_id = t.id
        ORDER BY r.checked_at DESC, r.id DESC
        LIMIT 1
      ) AS last_status_code,
      (
        SELECT r.error_message
        FROM monitor_runs r
        WHERE r.target_id = t.id
        ORDER BY r.checked_at DESC, r.id DESC
        LIMIT 1
      ) AS last_error_message,
      (
        SELECT r.checked_at
        FROM monitor_runs r
        WHERE r.target_id = t.id
        ORDER BY r.checked_at DESC, r.id DESC
        LIMIT 1
      ) AS last_checked_at
    FROM monitor_targets t
    ORDER BY t.id ASC
  ]])
end

function sn.md.ops_health_monitor.add_target(params)
  params = params or {}
  sn.md.ops_health_monitor.bootstrap()

  local name = tostring(params.name or "")
  local url = tostring(params.url or "")
  local expected_status = tonumber(params.expected_status or 200) or 200
  local timeout_seconds = tonumber(params.timeout_seconds or 5) or 5

  if name == "" then
    return nil, "name is required"
  end
  if not is_valid_url(url) then
    return nil, "url must start with http:// or https://"
  end
  if expected_status < 100 or expected_status > 599 then
    return nil, "expected_status must be a valid HTTP status code"
  end
  if timeout_seconds < 1 then
    timeout_seconds = 1
  end
  if timeout_seconds > 30 then
    timeout_seconds = 30
  end

  local existing = sn.db.query_one("SELECT id FROM monitor_targets WHERE url = ?", { url })
  if existing and existing.id ~= nil then
    sn.db.exec(
      "UPDATE monitor_targets SET name = ?, expected_status = ?, timeout_seconds = ?, enabled = 1 WHERE id = ?",
      { name, expected_status, timeout_seconds, existing.id }
    )
    return {
      ok = true,
      action = "updated",
      target_id = existing.id,
      name = name,
      url = url,
    }
  end

  local result = sn.db.exec(
    "INSERT INTO monitor_targets (name, url, expected_status, timeout_seconds, enabled) VALUES (?, ?, ?, ?, 1)",
    { name, url, expected_status, timeout_seconds }
  )

  return {
    ok = true,
    action = "created",
    target_id = result and result.last_insert_id or nil,
    name = name,
    url = url,
  }
end

function sn.md.ops_health_monitor.run_checks()
  sn.md.ops_health_monitor.bootstrap()

  local targets = sn.db.query([[
    SELECT id, name, url, expected_status, timeout_seconds
    FROM monitor_targets
    WHERE enabled = 1
    ORDER BY id ASC
  ]])

  local results = {}
  local failing = 0

  for _, target in ipairs(targets or {}) do
    local ok_http, resp = pcall(sn.http.get, target.url, {
      timeout = tonumber(target.timeout_seconds or 5) or 5,
    })

    local status_code = nil
    local error_message = nil
    local is_ok = false

    if ok_http and type(resp) == "table" then
      status_code = tonumber(resp.status or 0) or 0
      is_ok = status_code == tonumber(target.expected_status or 200)
      if not is_ok then
        error_message = "expected " .. tostring(target.expected_status) .. ", got " .. tostring(status_code)
      end
    else
      error_message = tostring(resp)
    end

    if not is_ok then
      failing = failing + 1
    end

    sn.db.exec([[
      INSERT INTO monitor_runs (target_id, target_name, url, expected_status, status_code, ok, error_message)
      VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], {
      target.id,
      target.name,
      target.url,
      target.expected_status,
      status_code or 0,
      is_ok and 1 or 0,
      error_message or "",
    })

    table.insert(results, {
      id = target.id,
      name = target.name,
      url = target.url,
      expected_status = tonumber(target.expected_status or 200) or 200,
      status_code = status_code,
      ok = is_ok,
      error_message = error_message,
    })
  end

  return {
    ok = failing == 0,
    checked = #(targets or {}),
    failing = failing,
    passing = (#(targets or {}) - failing),
    checked_at = sn.time.now(),
    results = results,
  }
end

function sn.md.ops_health_monitor.status()
  local targets = sn.md.ops_health_monitor.list_targets()
  local failing = 0
  local last_checked_at = nil

  for _, target in ipairs(targets or {}) do
    if tonumber(target.last_ok or 0) ~= 1 then
      failing = failing + 1
    end
    if not last_checked_at and target.last_checked_at ~= nil then
      last_checked_at = target.last_checked_at
    end
  end

  return {
    ok = failing == 0,
    total_targets = #(targets or {}),
    failing_targets = failing,
    healthy_targets = (#(targets or {}) - failing),
    last_checked_at = last_checked_at,
    targets = targets,
  }
end

function sn.md.ops_health_monitor.history(limit)
  sn.md.ops_health_monitor.bootstrap()

  local n = tonumber(limit or 20) or 20
  if n < 1 then
    n = 1
  end
  if n > 100 then
    n = 100
  end

  return sn.db.query([[
    SELECT id, target_id, target_name, url, expected_status, status_code, ok, error_message, checked_at
    FROM monitor_runs
    ORDER BY checked_at DESC, id DESC
    LIMIT ?
  ]], { n })
end
