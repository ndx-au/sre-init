function test_out_of_order_event_never_fetches_or_writes()
  local repo = sn.md.wp_repo
  sn.md.wp_repo = {get_checkpoint = function() return "1" end}
  local ok, err = pcall(sn.md.wp_events.apply, {}, {seq = 3, entity_id = 3, event_id = 3})
  sn.md.wp_repo = repo
  sn.test.eq(ok, false)
  sn.test.contains(tostring(err), "sequence gap")
end
