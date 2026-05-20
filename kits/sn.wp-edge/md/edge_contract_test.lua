function test_phase0_contract_requires_central()
  local contract = sn.md.wp_edge.phase0_contract()

  sn.test.eq(contract.requires_central, true)
  sn.test.eq(contract.source_authority, "sn.wp-central")
  sn.test.eq(contract.replication.consumes_canonical_assets, true)
  sn.test.eq(contract.replication.owns_publication, false)
end

function test_phase0_contract_declares_cache_dependencies()
  local contract = sn.md.wp_edge.phase0_contract()

  sn.test.eq(#contract.cache_dependencies >= 6, true)
  sn.test.eq(contract.cache_dependencies[1], "content:post:{id}")
end
