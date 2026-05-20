function before_each()
  sn.md = sn.md or {}
  sn.md.wp_central = {
    status_snapshot = function()
      return {
        ok = true,
        stack_stub = "wp-central",
        ingress = {
          harness_only = true,
        },
      }
    end
  }
end

function test_status_returns_phase0_snapshot()
  local result = main({})

  sn.test.eq(result.ok, true)
  sn.test.eq(result.stack_stub, "wp-central")
  sn.test.eq(result.ingress.harness_only, true)
end
