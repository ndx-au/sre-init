local records = {}
local next_id = 1

local function sort_desc(items)
  table.sort(items, function(a, b)
    return (a.id or 0) > (b.id or 0)
  end)
end

function before_each()
  records = {}
  next_id = 1

  sn.sleep = function() end
  sn.db = {
    exec = function(sql, params)
      if string.find(sql, "INSERT INTO invoice_records", 1, true) then
        local record = {
          id = next_id,
          invoice_number = params[1],
          client_name = params[2],
          contact_email = params[3],
          amount_cents = params[4],
          currency = params[5],
          due_date = params[6],
          status = params[7],
          notes = params[8],
        }
        next_id = next_id + 1
        table.insert(records, record)
        return { last_insert_id = record.id }
      end
      if string.find(sql, "UPDATE invoice_records", 1, true) then
        for _, record in ipairs(records) do
          if record.id == params[8] then
            record.client_name = params[1]
            record.contact_email = params[2]
            record.amount_cents = params[3]
            record.currency = params[4]
            record.due_date = params[5]
            record.status = params[6]
            record.notes = params[7]
          end
        end
        return { rows_affected = 1 }
      end
      return { rows_affected = 0 }
    end,
    query_one = function(sql, params)
      if string.find(sql, "SELECT id FROM invoice_records", 1, true) then
        for _, record in ipairs(records) do
          if record.invoice_number == params[1] then
            return { id = record.id }
          end
        end
        return nil
      end
      if string.find(sql, "COUNT%(%*%) AS total_invoices") then
        local totals = {
          total_invoices = #records,
          paid_invoices = 0,
          overdue_invoices = 0,
          sent_invoices = 0,
          draft_invoices = 0,
          outstanding_cents = 0,
        }
        for _, record in ipairs(records) do
          if record.status == "paid" then
            totals.paid_invoices = totals.paid_invoices + 1
          elseif record.status == "overdue" then
            totals.overdue_invoices = totals.overdue_invoices + 1
            totals.outstanding_cents = totals.outstanding_cents + record.amount_cents
          elseif record.status == "sent" then
            totals.sent_invoices = totals.sent_invoices + 1
            totals.outstanding_cents = totals.outstanding_cents + record.amount_cents
          elseif record.status == "draft" then
            totals.draft_invoices = totals.draft_invoices + 1
            totals.outstanding_cents = totals.outstanding_cents + record.amount_cents
          end
        end
        return totals
      end
      return nil
    end,
    query = function(sql)
      if string.find(sql, "FROM invoice_records", 1, true) then
        local out = {}
        for _, record in ipairs(records) do
          table.insert(out, {
            id = record.id,
            invoice_number = record.invoice_number,
            client_name = record.client_name,
            contact_email = record.contact_email,
            amount_cents = record.amount_cents,
            currency = record.currency,
            due_date = record.due_date,
            status = record.status,
            notes = record.notes,
          })
        end
        sort_desc(out)
        return out
      end
      return {}
    end,
  }
end

function test_invoices_record_creates_summary()
  local result, err = sn.md.business_invoices.record({
    invoice_number = "inv-2048",
    client_name = "Northwind Health",
    contact_email = "finance@northwind.example",
    amount = "1250",
    currency = "usd",
    due_date = "2026-03-31",
    status = "sent",
    notes = "Kickoff completed",
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.action, "created")
  sn.test.eq(result.invoice_number, "INV-2048")
  sn.test.eq(result.amount, "USD 1250.00")
  sn.test.contains(result.summary, "currently sent")
end

function test_invoices_status_counts_open_amounts()
  sn.md.business_invoices.record({
    invoice_number = "INV-1",
    client_name = "Acme",
    contact_email = "a@acme.example",
    amount = "100",
    currency = "USD",
    due_date = "2026-03-31",
    status = "paid",
  })
  sn.md.business_invoices.record({
    invoice_number = "INV-2",
    client_name = "Beta",
    contact_email = "b@beta.example",
    amount = "250",
    currency = "USD",
    due_date = "2026-04-15",
    status = "sent",
  })

  local status = sn.md.business_invoices.status()

  sn.test.eq(status.total_invoices, 2)
  sn.test.eq(status.paid_invoices, 1)
  sn.test.eq(status.sent_invoices, 1)
  sn.test.eq(status.outstanding, "USD 250.00")
end
