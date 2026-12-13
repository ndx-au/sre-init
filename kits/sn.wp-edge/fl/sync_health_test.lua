function test_sync_health_before_full_sync()
  sn.md = {wp_repo = {
    bootstrap = function() end,
    get_checkpoint = function(k)
      if k == "last_ack_seq" then return "23" end
    end,
    content_count = function(_, status) return status == "draft" and 2 or 0 end,
  }}
  local result = wp_sync_health({})
  sn.test.eq(result.healthy, false)
  sn.test.eq(result.sync.last_ack_seq, 23)
  sn.test.eq(result.content.drafts, 4)
end
