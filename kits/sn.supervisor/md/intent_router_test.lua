function test_intent_router_routes_itops_keywords()
  local result = sn.md.intent_router.route({
    text = "deploy incident on api service"
  })

  sn.test.eq(result.queue, "itops")
end

function test_intent_router_routes_support_keywords()
  local result = sn.md.intent_router.route({
    text = "customer refund ticket"
  })

  sn.test.eq(result.queue, "support")
end
