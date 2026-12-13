function before_each()
  sn.md = sn.md or {}
  sn.md.wp_edge = {
    status_snapshot = function()
      return {
        ok = true,
        source_authority = "sn.wp-central",
        cache_dependency_count = 7,
      }
    end
  }
end

function test_status_returns_edge_contract_snapshot()
  local result = wp_status({})

  sn.test.eq(result.ok, true)
  sn.test.eq(result.source_authority, "sn.wp-central")
  sn.test.eq(result.cache_dependency_count, 7)
end
