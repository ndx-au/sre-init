function test_full_sync_stops_before_import_when_unreachable()
  ctx = {secret = function() return nil end}
  local bootstrapped = false
  sn.md = {
    wp_repo = {bootstrap = function() bootstrapped = true end},
    wp_normalize = {},
    wp_client = {new = function()
      return {status = function() return {ok = false, err = "offline"} end}
    end},
  }
  local result = wp_full_sync({})
  sn.test.eq(bootstrapped, true)
  sn.test.eq(result.ok, false)
  sn.test.eq(result.err, "WordPress unreachable")
  sn.test.eq(result.detail, "offline")
end
