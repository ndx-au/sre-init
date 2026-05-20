if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.sales_leads = {}
local bootstrapped = false

local function bootstrap()
  if bootstrapped then
    return
  end
  sn.db.exec([[
    CREATE TABLE IF NOT EXISTS sales_leads (
      id INTEGER PRIMARY KEY,
      full_name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      company TEXT NOT NULL,
      inquiry TEXT NOT NULL,
      source TEXT NOT NULL,
      score INTEGER NOT NULL DEFAULT 0,
      tier TEXT NOT NULL DEFAULT 'cold',
      summary TEXT NOT NULL DEFAULT '',
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  ]])
  sn.db.exec("CREATE INDEX IF NOT EXISTS idx_sales_leads_tier ON sales_leads(tier)")
  sn.db.exec("CREATE INDEX IF NOT EXISTS idx_sales_leads_created_at ON sales_leads(created_at DESC)")
  bootstrapped = true
end

local function normalize(value, fallback)
  if type(value) == "string" and value ~= "" then
    return value
  end
  return fallback or ""
end

local function score_lead(email, company, inquiry)
  local score = 25
  local lower_email = string.lower(email or "")
  local lower_company = string.lower(company or "")
  local lower_inquiry = string.lower(inquiry or "")

  if string.find(lower_email, "@gmail.com", 1, true) == nil and string.find(lower_email, "@yahoo.com", 1, true) == nil then
    score = score + 25
  end
  if #company >= 4 then
    score = score + 20
  end
  if string.find(lower_inquiry, "demo", 1, true) or string.find(lower_inquiry, "pricing", 1, true) or string.find(lower_inquiry, "automation", 1, true) then
    score = score + 20
  end
  if string.find(lower_company, "labs", 1, true) or string.find(lower_company, "systems", 1, true) or string.find(lower_company, "cloud", 1, true) then
    score = score + 10
  end

  local tier = "cold"
  if score >= 75 then
    tier = "hot"
  elseif score >= 50 then
    tier = "warm"
  end
  return score, tier
end

local function summarize(full_name, company, inquiry, tier)
  local summary = full_name .. " from " .. company .. " submitted a " .. tier .. " lead."
  if inquiry ~= "" then
    summary = summary .. " Key interest: " .. inquiry
  end
  return summary
end

function sn.md.sales_leads.capture(params)
  bootstrap()
  params = params or {}

  local full_name = normalize(params.full_name)
  local email = string.lower(normalize(params.email))
  local company = normalize(params.company)
  local inquiry = normalize(params.inquiry)
  local source = normalize(params.source, "web-form")

  if full_name == "" then
    return nil, "full_name is required"
  end
  if email == "" or string.find(email, "@", 1, true) == nil then
    return nil, "valid email is required"
  end
  if company == "" then
    return nil, "company is required"
  end
  if inquiry == "" then
    return nil, "inquiry is required"
  end

  local score, tier = score_lead(email, company, inquiry)
  local summary = summarize(full_name, company, inquiry, tier)

  local existing = sn.db.query_one("SELECT id FROM sales_leads WHERE email = ?", { email })
  if existing and existing.id ~= nil then
    sn.db.exec([[
      UPDATE sales_leads
      SET full_name = ?, company = ?, inquiry = ?, source = ?, score = ?, tier = ?, summary = ?, updated_at = CURRENT_TIMESTAMP
      WHERE id = ?
    ]], { full_name, company, inquiry, source, score, tier, summary, existing.id })
    return {
      ok = true,
      action = "updated",
      lead_id = existing.id,
      full_name = full_name,
      email = email,
      company = company,
      score = score,
      tier = tier,
      summary = summary,
    }
  end

  local result = sn.db.exec([[
    INSERT INTO sales_leads (full_name, email, company, inquiry, source, score, tier, summary)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
  ]], { full_name, email, company, inquiry, source, score, tier, summary })

  return {
    ok = true,
    action = "created",
    lead_id = result and result.last_insert_id or nil,
    full_name = full_name,
    email = email,
    company = company,
    score = score,
    tier = tier,
    summary = summary,
  }
end

function sn.md.sales_leads.status()
  bootstrap()
  local leads = sn.db.query([[
    SELECT id, full_name, email, company, source, score, tier, summary, created_at, updated_at
    FROM sales_leads
    ORDER BY updated_at DESC, id DESC
    LIMIT 12
  ]])
  local totals = sn.db.query_one([[
    SELECT
      COUNT(*) AS total_leads,
      SUM(CASE WHEN tier = 'hot' THEN 1 ELSE 0 END) AS hot_leads,
      SUM(CASE WHEN tier = 'warm' THEN 1 ELSE 0 END) AS warm_leads,
      SUM(CASE WHEN tier = 'cold' THEN 1 ELSE 0 END) AS cold_leads
    FROM sales_leads
  ]]) or {}

  return {
    ok = true,
    total_leads = tonumber(totals.total_leads or 0) or 0,
    hot_leads = tonumber(totals.hot_leads or 0) or 0,
    warm_leads = tonumber(totals.warm_leads or 0) or 0,
    cold_leads = tonumber(totals.cold_leads or 0) or 0,
    leads = leads or {},
  }
end

return sn.md.sales_leads
