function before_each()
  sn.md = sn.md or {}
  sn.md.sales_leads = {
    capture = function(params)
      return {
        ok = true,
        email = params.email,
        tier = "hot",
      }, nil
    end
  }
end

function test_capture_submit_routes_form_payload()
  local result = run({
    form = {
      email = "alex@northstar-systems.com",
    }
  })

  sn.test.eq(result.ok, true)
  sn.test.eq(result.email, "alex@northstar-systems.com")
  sn.test.eq(result.tier, "hot")
end
