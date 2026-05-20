if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.business_invoices = {}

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

local function bootstrap()
  if bootstrapped then
    return
  end
  with_retry(function()
    return sn.db.exec([[
    CREATE TABLE IF NOT EXISTS invoice_records (
      id INTEGER PRIMARY KEY,
      invoice_number TEXT NOT NULL UNIQUE,
      client_name TEXT NOT NULL,
      contact_email TEXT NOT NULL,
      amount_cents INTEGER NOT NULL,
      currency TEXT NOT NULL DEFAULT 'USD',
      due_date TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'draft',
      notes TEXT NOT NULL DEFAULT '',
      updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    )
  ]])
  end)
  with_retry(function()
    return sn.db.exec("CREATE INDEX IF NOT EXISTS idx_invoice_records_status ON invoice_records(status)")
  end)
  with_retry(function()
    return sn.db.exec("CREATE INDEX IF NOT EXISTS idx_invoice_records_due_date ON invoice_records(due_date DESC)")
  end)
  bootstrapped = true
end

local function normalize(value, fallback)
  if type(value) == "string" and value ~= "" then
    return value
  end
  return fallback or ""
end

local function normalize_email(value)
  return string.lower(normalize(value))
end

local function parse_amount(value)
  local text = normalize(value)
  if text == "" then
    return nil
  end
  local amount = tonumber(text)
  if amount == nil then
    return nil
  end
  return math.floor((amount * 100) + 0.5)
end

local function format_amount(cents, currency)
  local value = tonumber(cents or 0) or 0
  return string.format("%s %.2f", currency or "USD", value / 100.0)
end

local function infer_status(explicit_status, due_date, notes)
  local status = string.lower(normalize(explicit_status, "sent"))
  if status == "paid" or status == "draft" or status == "sent" or status == "overdue" then
    return status
  end

  local lower_notes = string.lower(normalize(notes))
  if string.find(lower_notes, "paid", 1, true) then
    return "paid"
  end
  if string.find(lower_notes, "draft", 1, true) then
    return "draft"
  end
  if due_date ~= "" then
    local today = os.date("!%Y-%m-%d")
    if due_date < today then
      return "overdue"
    end
  end
  return "sent"
end

local function summary_line(invoice_number, client_name, amount_label, status)
  return string.format("Invoice %s for %s is currently %s at %s.", invoice_number, client_name, status, amount_label)
end

function sn.md.business_invoices.record(params)
  bootstrap()
  params = params or {}

  local invoice_number = string.upper(normalize(params.invoice_number))
  local client_name = normalize(params.client_name)
  local contact_email = normalize_email(params.contact_email)
  local amount_cents = parse_amount(params.amount)
  local currency = string.upper(normalize(params.currency, "USD"))
  local due_date = normalize(params.due_date)
  local notes = normalize(params.notes)
  local status = infer_status(params.status, due_date, notes)

  if invoice_number == "" then
    return nil, "invoice_number is required"
  end
  if client_name == "" then
    return nil, "client_name is required"
  end
  if contact_email == "" or string.find(contact_email, "@", 1, true) == nil then
    return nil, "valid contact_email is required"
  end
  if amount_cents == nil or amount_cents <= 0 then
    return nil, "amount must be greater than zero"
  end
  if due_date == "" then
    return nil, "due_date is required"
  end

  local amount_label = format_amount(amount_cents, currency)
  local existing = with_retry(function()
    return sn.db.query_one("SELECT id FROM invoice_records WHERE invoice_number = ?", { invoice_number })
  end)

  if existing and existing.id ~= nil then
    with_retry(function()
      return sn.db.exec([[
      UPDATE invoice_records
      SET client_name = ?, contact_email = ?, amount_cents = ?, currency = ?, due_date = ?, status = ?, notes = ?, updated_at = CURRENT_TIMESTAMP
      WHERE id = ?
    ]], { client_name, contact_email, amount_cents, currency, due_date, status, notes, existing.id })
    end)
    return {
      ok = true,
      action = "updated",
      invoice_id = existing.id,
      invoice_number = invoice_number,
      client_name = client_name,
      contact_email = contact_email,
      amount = amount_label,
      status = status,
      due_date = due_date,
      notes = notes,
      summary = summary_line(invoice_number, client_name, amount_label, status),
    }
  end

  local result = with_retry(function()
    return sn.db.exec([[
    INSERT INTO invoice_records (invoice_number, client_name, contact_email, amount_cents, currency, due_date, status, notes)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
  ]], { invoice_number, client_name, contact_email, amount_cents, currency, due_date, status, notes })
  end)

  return {
    ok = true,
    action = "created",
    invoice_id = result and result.last_insert_id or nil,
    invoice_number = invoice_number,
    client_name = client_name,
    contact_email = contact_email,
    amount = amount_label,
    status = status,
    due_date = due_date,
    notes = notes,
    summary = summary_line(invoice_number, client_name, amount_label, status),
  }
end

function sn.md.business_invoices.status()
  bootstrap()
  local invoices = with_retry(function()
    return sn.db.query([[
    SELECT id, invoice_number, client_name, contact_email, amount_cents, currency, due_date, status, notes, created_at, updated_at
    FROM invoice_records
    ORDER BY updated_at DESC, id DESC
    LIMIT 12
  ]])
  end) or {}

  local totals = with_retry(function()
    return sn.db.query_one([[
    SELECT
      COUNT(*) AS total_invoices,
      SUM(CASE WHEN status = 'paid' THEN 1 ELSE 0 END) AS paid_invoices,
      SUM(CASE WHEN status = 'overdue' THEN 1 ELSE 0 END) AS overdue_invoices,
      SUM(CASE WHEN status = 'sent' THEN 1 ELSE 0 END) AS sent_invoices,
      SUM(CASE WHEN status = 'draft' THEN 1 ELSE 0 END) AS draft_invoices,
      COALESCE(SUM(CASE WHEN status != 'paid' THEN amount_cents ELSE 0 END), 0) AS outstanding_cents
    FROM invoice_records
  ]])
  end) or {}

  for _, invoice in ipairs(invoices) do
    invoice.amount = format_amount(invoice.amount_cents, invoice.currency)
  end

  return {
    ok = true,
    total_invoices = tonumber(totals.total_invoices or 0) or 0,
    paid_invoices = tonumber(totals.paid_invoices or 0) or 0,
    overdue_invoices = tonumber(totals.overdue_invoices or 0) or 0,
    sent_invoices = tonumber(totals.sent_invoices or 0) or 0,
    draft_invoices = tonumber(totals.draft_invoices or 0) or 0,
    outstanding = format_amount(totals.outstanding_cents, "USD"),
    invoices = invoices,
  }
end

return sn.md.business_invoices
