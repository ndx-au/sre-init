if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.wp_preview = sn.md.wp_preview or {}

local contract = {
  requires_central = true,
  source_authority = "sn.wp-central",
  role = "preview",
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

function sn.md.wp_preview.phase0_contract()
  return contract
end

function sn.md.wp_preview.status_snapshot()
  return {
    ok = true,
    role = contract.role,
    source_authority = contract.source_authority,
    rendering = contract.rendering,
    template_source = contract.template_source,
  }
end
