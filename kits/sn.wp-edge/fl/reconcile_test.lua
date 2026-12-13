function test_reconcile_empty_feed_preserves_cursor()
  ctx = {secret = function() return nil end, log = function() end}
  local checkpoints = {last_ack_seq = "42"}
  local requested
  sn.md = {
    wp_repo = {
      bootstrap = function() end,
      get_checkpoint = function(k) return checkpoints[k] end,
      set_checkpoint = function(k, v) checkpoints[k] = v end,
    },
    wp_normalize = {},
    wp_client = {new = function()
      return {fetch_events = function(_, cursor, limit)
        requested = cursor
        sn.test.eq(limit, 100)
        return {ok = true, data = {events = {}}}
      end}
    end},
  }
  local result = wp_reconcile({})
  sn.test.eq(requested, 42)
  sn.test.eq(result.ok, true)
  sn.test.eq(result.processed, 0)
  sn.test.eq(result.last_seq, 42)
  sn.test.eq(checkpoints.last_ack_seq, "42")
end
