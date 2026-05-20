function before_each()
  sn.md = sn.md or {}
  sn.md.business_invoices = {
    record = function(params)
      return {
        ok = true,
        invoice_number = params.invoice_number,
        status = "sent",
      }, nil
    end
  }
end

function test_record_invoice_routes_form_payload()
  local result = run({
    form = {
      invoice_number = "INV-2048",
    }
  })

  sn.test.eq(result.ok, true)
  sn.test.eq(result.invoice_number, "INV-2048")
  sn.test.eq(result.status, "sent")
end
