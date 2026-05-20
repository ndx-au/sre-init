function test_ticket_policy_marks_outage_as_p1()
  local result = sn.md.ticket_policy.classify({
    text = "production down after deploy"
  })

  sn.test.eq(result.priority, "p1")
  sn.test.eq(result.escalate, true)
end
