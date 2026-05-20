if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.feedback_summary = {}
local bootstrapped = false

local function with_retry(fn)
  local last_err = nil
  for attempt = 1, 5 do
    local ok, value = pcall(fn)
    if ok then
      return value
    end
    last_err = tostring(value)
    if not string.find(last_err, "SQLITE_BUSY", 1, true) and not string.find(last_err, "database is locked", 1, true) then
      error(value)
    end
    if sn.sleep then
      sn.sleep(40 * attempt)
    end
  end
  error(last_err or "database operation failed")
end

local THEMES = {
  { key = "ui", label = "UI/UX", terms = { "ui", "ux", "design", "layout", "dashboard", "editor" } },
  { key = "performance", label = "Performance", terms = { "slow", "latency", "fast", "performance", "speed" } },
  { key = "ai", label = "AI Features", terms = { "ai", "agent", "model", "rag", "memory", "llm" } },
  { key = "workflow", label = "Workflow Fit", terms = { "workflow", "automation", "flow", "trigger", "integration" } },
  { key = "documentation", label = "Documentation", terms = { "docs", "documentation", "guide", "explain", "example" } },
}

local function bootstrap()
  if bootstrapped then
    return
  end
  with_retry(function()
    return sn.db.exec([[
    CREATE TABLE IF NOT EXISTS feedback_entries (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL,
      email TEXT NOT NULL,
      rating INTEGER NOT NULL,
      area TEXT NOT NULL,
      message TEXT NOT NULL,
      dominant_theme TEXT NOT NULL DEFAULT 'general',
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  ]])
  end)
  with_retry(function()
    return sn.db.exec("CREATE INDEX IF NOT EXISTS idx_feedback_entries_created_at ON feedback_entries(created_at DESC)")
  end)
  with_retry(function()
    return sn.db.exec("CREATE INDEX IF NOT EXISTS idx_feedback_entries_theme ON feedback_entries(dominant_theme)")
  end)
  bootstrapped = true
end

local function normalize(value, fallback)
  if type(value) == "string" and value ~= "" then
    return value
  end
  return fallback or ""
end

local function score_themes(message)
  local lower = string.lower(message or "")
  local scores = {}
  for _, theme in ipairs(THEMES) do
    scores[theme.key] = 0
    for _, term in ipairs(theme.terms) do
      if string.find(lower, term, 1, true) then
        scores[theme.key] = scores[theme.key] + 1
      end
    end
  end
  return scores
end

local function dominant_theme(scores)
  local bestKey = "general"
  local bestScore = 0
  for _, theme in ipairs(THEMES) do
    local score = tonumber(scores[theme.key] or 0) or 0
    if score > bestScore then
      bestKey = theme.key
      bestScore = score
    end
  end
  return bestKey
end

local function theme_label(key)
  for _, theme in ipairs(THEMES) do
    if theme.key == key then
      return theme.label
    end
  end
  return "General"
end

local function build_summary(entries)
  local total = #(entries or {})
  local ratingSum = 0
  local themeCounts = {}
  local areaCounts = {}

  for _, entry in ipairs(entries or {}) do
    ratingSum = ratingSum + (tonumber(entry.rating or 0) or 0)
    local theme = normalize(entry.dominant_theme, "general")
    themeCounts[theme] = (themeCounts[theme] or 0) + 1
    local area = normalize(entry.area, "general")
    areaCounts[area] = (areaCounts[area] or 0) + 1
  end

  local topTheme = "general"
  local topThemeCount = 0
  for theme, count in pairs(themeCounts) do
    if count > topThemeCount then
      topTheme = theme
      topThemeCount = count
    end
  end

  local topArea = "general"
  local topAreaCount = 0
  for area, count in pairs(areaCounts) do
    if count > topAreaCount then
      topArea = area
      topAreaCount = count
    end
  end

  local average = 0
  if total > 0 then
    average = ratingSum / total
  end

  local headline = string.format(
    "%d feedback entries with an average score of %.1f/5. Most common theme: %s. Most discussed area: %s.",
    total,
    average,
    theme_label(topTheme),
    topArea
  )

  return {
    total_entries = total,
    average_rating = average,
    top_theme = topTheme,
    top_theme_label = theme_label(topTheme),
    top_area = topArea,
    headline = headline,
    theme_counts = themeCounts,
  }
end

function sn.md.feedback_summary.submit(params)
  bootstrap()
  params = params or {}

  local name = normalize(params.name)
  local email = string.lower(normalize(params.email))
  local message = normalize(params.message)
  local area = normalize(params.area, "dashboard")
  local rating = tonumber(params.rating or 0) or 0

  if name == "" then
    return nil, "name is required"
  end
  if email == "" or string.find(email, "@", 1, true) == nil then
    return nil, "valid email is required"
  end
  if message == "" then
    return nil, "message is required"
  end
  if rating < 1 or rating > 5 then
    return nil, "rating must be between 1 and 5"
  end

  local scores = score_themes(message)
  local dominant = dominant_theme(scores)
  local result = with_retry(function()
    return sn.db.exec([[
    INSERT INTO feedback_entries (name, email, rating, area, message, dominant_theme)
    VALUES (?, ?, ?, ?, ?, ?)
  ]], { name, email, rating, area, message, dominant })
  end)

  local entries = with_retry(function()
    return sn.db.query([[
    SELECT id, name, email, rating, area, message, dominant_theme, created_at
    FROM feedback_entries
    ORDER BY created_at DESC, id DESC
    LIMIT 12
  ]])
  end)

  local summary = build_summary(entries or {})
  return {
    ok = true,
    action = "created",
    entry_id = result and result.last_insert_id or nil,
    dominant_theme = dominant,
    dominant_theme_label = theme_label(dominant),
    summary = summary,
  }
end

function sn.md.feedback_summary.status()
  bootstrap()
  local entries = with_retry(function()
    return sn.db.query([[
    SELECT id, name, email, rating, area, message, dominant_theme, created_at
    FROM feedback_entries
    ORDER BY created_at DESC, id DESC
    LIMIT 12
  ]])
  end)
  local summary = build_summary(entries or {})
  summary.ok = true
  summary.entries = entries or {}
  return summary
end

return sn.md.feedback_summary
