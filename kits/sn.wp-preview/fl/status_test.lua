function before_each()
  sn.md = sn.md or {}
  sn.md.wp_preview = {
    status_snapshot = function()
      return {
        ok = true,
        role = "preview",
        source_authority = "sn.wp-central",
        rendering = {
          uses_local_schema = true,
          fetches_drafts_live = true,
          page_cache_enabled = false,
          shares_templates_with_edge = true,
        },
        template_source = {
          canonical = true,
          dispatch_folder = "_data/wp-edge-kit",
          synced_dirs = {"tp", "pb", "pg"},
        },
      }
    end
  }
end

function test_status_returns_preview_contract_snapshot()
  local result = main({})

  sn.test.eq(result.ok, true)
  sn.test.eq(result.role, "preview")
  sn.test.eq(result.source_authority, "sn.wp-central")
  sn.test.eq(result.rendering.fetches_drafts_live, true)
  sn.test.eq(result.template_source.canonical, true)
end
