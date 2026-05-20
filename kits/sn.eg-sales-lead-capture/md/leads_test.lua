local leads = {}
local next_id = 1

function before_each()
  leads = {}
  next_id = 1

  sn.db = {
    exec = function(sql, params)
      if string.find(sql, "INSERT INTO sales_leads", 1, true) then
        local lead = {
          id = next_id,
          full_name = params[1],
          email = params[2],
          company = params[3],
          inquiry = params[4],
          source = params[5],
          score = params[6],
          tier = params[7],
          summary = params[8],
        }
        next_id = next_id + 1
        table.insert(leads, lead)
        return { last_insert_id = lead.id }
      end
      if string.find(sql, "UPDATE sales_leads", 1, true) then
        for _, lead in ipairs(leads) do
          if lead.id == params[8] then
            lead.full_name = params[1]
            lead.company = params[2]
            lead.inquiry = params[3]
            lead.source = params[4]
            lead.score = params[5]
            lead.tier = params[6]
            lead.summary = params[7]
          end
        end
        return { rows_affected = 1 }
      end
      return { rows_affected = 0 }
    end,
    query_one = function(sql, params)
      if string.find(sql, "SELECT id FROM sales_leads", 1, true) then
        for _, lead in ipairs(leads) do
          if lead.email == params[1] then
            return { id = lead.id }
          end
        end
      end
      if string.find(sql, "COUNT%(%*%) AS total_leads") then
        local totals = {
          total_leads = #leads,
          hot_leads = 0,
          warm_leads = 0,
          cold_leads = 0,
        }
        for _, lead in ipairs(leads) do
          if lead.tier == "hot" then
            totals.hot_leads = totals.hot_leads + 1
          elseif lead.tier == "warm" then
            totals.warm_leads = totals.warm_leads + 1
          else
            totals.cold_leads = totals.cold_leads + 1
          end
        end
        return totals
      end
      return nil
    end,
    query = function(sql)
      if string.find(sql, "FROM sales_leads", 1, true) then
        return leads
      end
      return {}
    end,
  }
end

function test_sales_leads_capture_scores_hot_lead()
  local result, err = sn.md.sales_leads.capture({
    full_name = "Alex Morgan",
    email = "alex@northstar-systems.com",
    company = "Northstar Systems",
    source = "website-demo",
    inquiry = "We want pricing and a demo for automation.",
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.action, "created")
  sn.test.eq(result.tier, "hot")
  sn.test.eq(result.score, 100)
end

function test_sales_leads_status_counts_tiers()
  sn.md.sales_leads.capture({
    full_name = "Alex Morgan",
    email = "alex@northstar-systems.com",
    company = "Northstar Systems",
    source = "website-demo",
    inquiry = "We want pricing and a demo for automation.",
  })
  sn.md.sales_leads.capture({
    full_name = "Pat Lee",
    email = "pat@gmail.com",
    company = "Solo",
    source = "web-form",
    inquiry = "Hello there",
  })

  local status = sn.md.sales_leads.status()

  sn.test.eq(status.total_leads, 2)
  sn.test.eq(status.hot_leads, 1)
  sn.test.eq(status.cold_leads, 1)
end
