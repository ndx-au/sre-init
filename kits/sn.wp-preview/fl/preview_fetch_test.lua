function test_preview_fetch_requires_post_id()
  sn.md = {wp_repo = {}, wp_client = {}, wp_normalize = {}}
  local result = wp_preview_fetch({preview = true})
  sn.test.eq(result.ok, false)
  sn.test.eq(result.err, "MISSING_ID")
end
