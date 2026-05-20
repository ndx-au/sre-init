function before_each()
  sn.md = sn.md or {}
  sn.md.ops_health_monitor = {
    status = function()
      return {
        ok = true,
        total_targets = 2,
      }
    end
  }
end

function test_status_returns_monitor_summary()
  local result = main({})

  sn.test.eq(result.ok, true)
  sn.test.eq(result.total_targets, 2)
end
