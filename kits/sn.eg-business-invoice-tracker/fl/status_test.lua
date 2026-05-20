function before_each()
  sn.md = sn.md or {}
  sn.md.business_invoices = {
    status = function()
      return {
        ok = true,
        total_invoices = 3,
      }
    end
  }
end

function test_status_returns_invoice_rollup()
  local result = main({})

  sn.test.eq(result.ok, true)
  sn.test.eq(result.total_invoices, 3)
end
