function test_preview_contract_requires_central()
  local c = sn.md.wp_preview.phase0_contract()

  sn.test.eq(c.requires_central, true)
  sn.test.eq(c.source_authority, "sn.wp-central")
  sn.test.eq(c.role, "preview")
end

function test_preview_contract_rendering_config()
  local c = sn.md.wp_preview.phase0_contract()

  sn.test.eq(c.rendering.uses_local_schema, true)
  sn.test.eq(c.rendering.fetches_drafts_live, true)
  sn.test.eq(c.rendering.page_cache_enabled, false)
  sn.test.eq(c.rendering.shares_templates_with_edge, true)
end

function test_preview_is_canonical_template_source()
  local c = sn.md.wp_preview.phase0_contract()

  sn.test.eq(c.template_source.canonical, true)
  sn.test.eq(c.template_source.dispatch_folder, "_data/wp-edge-kit")
  sn.test.eq(#c.template_source.synced_dirs, 3)
end
