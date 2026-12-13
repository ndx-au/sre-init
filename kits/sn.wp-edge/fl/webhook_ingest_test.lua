function test_webhook_rejects_unconfigured_event_before_writing()
  ctx = {trigger_type = "webhook", secret = function() return nil end, log = function() end,
    req = {headers = {}, body = "{}"}}
  sn.md = {wp_repo = {}, wp_client = {}, wp_normalize = {}}
  local result = wp_webhook_ingest({})
  sn.test.eq(result.ok, false)
  sn.test.eq(result.err, "INVALID_SIGNATURE")
end

function test_manual_invocation_cannot_apply_an_event()
  ctx = {trigger_type = "manual", secret = function() return "fixture" end}
  local result = wp_webhook_ingest({event_id = 1})
  sn.test.eq(result.ok, false)
  sn.test.eq(result.err, "INVALID_SIGNATURE")
end
