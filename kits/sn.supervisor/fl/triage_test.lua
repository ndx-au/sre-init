function before_each()
  sn.md = sn.md or {}
  sn.md.intent_router = {
    route = function(params)
      if string.find(params.text or "", "incident", 1, true) then
        return { queue = "itops", confidence = 0.99 }
      end
      return { queue = "general", confidence = 0.5 }
    end
  }
end

function test_triage_returns_trace_payload()
  local result, err = main({
    text = "incident on db cluster",
    reason = "ops-escalation",
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.queue, "itops")
  sn.test.eq(result.trace.reason, "ops-escalation")
end
