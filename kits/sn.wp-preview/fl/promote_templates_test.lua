function test_promote_templates_returns_manual_dispatch_plan()
  ctx = {log = function() end}
  local result = wp_promote_templates({})
  sn.test.eq(result.source, "sn.wp-preview")
  sn.test.eq(result.destination, "_data/wp-edge-kit")
  sn.test.eq(table.concat(result.dirs, ","), "tp,pb,pg")
  sn.test.contains(result.instructions, "Run manually")
  sn.test.contains(result.instructions, "cp -R sn.wp-preview/$d/. _data/wp-edge-kit/$d/")
end
