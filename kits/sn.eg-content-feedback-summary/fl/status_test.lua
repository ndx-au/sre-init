function before_each()
  sn.md = sn.md or {}
  sn.md.feedback_summary = {
    status = function()
      return {
        ok = true,
        total_entries = 4,
      }
    end
  }
end

function test_status_returns_feedback_summary()
  local result = main({})

  sn.test.eq(result.ok, true)
  sn.test.eq(result.total_entries, 4)
end
