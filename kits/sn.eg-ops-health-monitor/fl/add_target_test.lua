function before_each()
  sn.md = sn.md or {}
  sn.md.ops_health_monitor = {
    add_target = function(params)
      return {
        ok = true,
        action = "created",
        name = params.name,
        url = params.url,
      }, nil
    end
  }
end

function test_add_target_routes_form_payload()
  local result = run({
    form = {
      name = "Harness Health",
      url = "http://localhost:8085/hl",
    }
  })

  sn.test.eq(result.ok, true)
  sn.test.eq(result.name, "Harness Health")
  sn.test.eq(result.url, "http://localhost:8085/hl")
end
