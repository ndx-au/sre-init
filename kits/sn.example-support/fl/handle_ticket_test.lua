function before_each()
  sn.md = sn.md or {}
  sn.md.ticket_policy = {
    classify = function()
      return { priority = "p2", escalate = false }
    end
  }
  sn.ai = {
    chat = function()
      return { message = { content = "We are investigating your billing issue." } }
    end
  }
end

function test_handle_ticket_uses_policy_and_ai_reply()
  local result, err = main({
    text = "billing refund request"
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.priority, "p2")
  sn.test.contains(result.reply, "investigating")
end
