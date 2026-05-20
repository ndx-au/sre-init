function before_each()
  sn.md = sn.md or {}
  sn.md.ops_health_monitor = {
    history = function(limit)
      return {
        {
          id = 1,
          target_name = "Harness Health",
          ok = true,
        }
      }
    end
  }
end

function test_history_returns_recent_runs()
  local runs = sn.md.ops_health_monitor.history(5)

  sn.test.eq(#runs, 1)
  sn.test.eq(runs[1].target_name, "Harness Health")
end
