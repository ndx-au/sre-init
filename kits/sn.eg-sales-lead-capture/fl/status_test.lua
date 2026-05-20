function before_each()
  sn.md = sn.md or {}
  sn.md.sales_leads = {
    status = function()
      return {
        ok = true,
        total_leads = 2,
      }
    end
  }
end

function test_status_returns_lead_summary()
  local result = main({})

  sn.test.eq(result.ok, true)
  sn.test.eq(result.total_leads, 2)
end
