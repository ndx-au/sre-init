if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.wp_central = sn.md.wp_central or {}

local contract = {
  stack_stub = "wp-central",
  wordpress_internal_origin = "http://127.0.0.1:18080",
  ingress = {
    harness_only = true,
    wordpress_public_port = 8800,
    dedicated_wp_port = true,
    tailnet_admin_via_wp_port = true,
    raw_wordpress_public = false,
    upstream_reverse_proxy_optional = true,
    acme_managed_by_harness = false,
  },
  replication = {
    central_is_authority = true,
    edge_consumes_canonical_assets = true,
    edge_consumes_canonical_routes = true,
  },
}

function sn.md.wp_central.phase0_contract()
  return contract
end

function sn.md.wp_central.status_snapshot()
  return {
    ok = true,
    stack_stub = contract.stack_stub,
    wordpress_internal_origin = contract.wordpress_internal_origin,
    ingress = contract.ingress,
    replication = contract.replication,
  }
end
