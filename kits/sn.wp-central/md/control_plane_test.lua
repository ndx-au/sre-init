function test_phase0_contract_locks_ingress_boundary()
  local contract = sn.md.wp_central.phase0_contract()

  sn.test.eq(contract.stack_stub, "wp-central")
  sn.test.eq(contract.ingress.harness_only, true)
  sn.test.eq(contract.ingress.dedicated_wp_port, true)
  sn.test.eq(contract.ingress.tailnet_admin_via_wp_port, true)
  sn.test.eq(contract.ingress.raw_wordpress_public, false)
  sn.test.eq(contract.ingress.upstream_reverse_proxy_optional, true)
  sn.test.eq(contract.ingress.acme_managed_by_harness, false)
end

function test_status_snapshot_reports_replication_authority()
  local status = sn.md.wp_central.status_snapshot()

  sn.test.eq(status.ok, true)
  sn.test.eq(status.replication.central_is_authority, true)
  sn.test.eq(status.replication.edge_consumes_canonical_assets, true)
  sn.test.eq(status.replication.edge_consumes_canonical_routes, true)
end
