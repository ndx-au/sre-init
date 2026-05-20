function before_each()
  ctx = {
    log = function() end
  }
  sn.md = sn.md or {}
  sn.md.ops_health_monitor = {
    run_checks = function()
      return {
        ok = false,
        failing = 1,
        checked = 2,
      }
    end
  }
end

function test_run_check_returns_summary()
  local result = sn.md.ops_health_monitor.run_checks()

  sn.test.eq(result.ok, false)
  sn.test.eq(result.failing, 1)
  sn.test.eq(result.checked, 2)
end
