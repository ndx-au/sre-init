if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.wp_edge = sn.md.wp_edge or {}

local contract = {
  requires_central = true,
  source_authority = "sn.wp-central",
  replication = {
    consumes_canonical_assets = true,
    consumes_canonical_routes = true,
    owns_public_rendering = true,
    owns_publication = false,
  },
  cache_dependencies = {
    "content:post:{id}",
    "content:page:{id}",
    "slug:{slug}",
    "taxonomy:category:{id}",
    "taxonomy:tag:{id}",
    "listing:home",
    "listing:post-type:{type}",
  },
}

function sn.md.wp_edge.phase0_contract()
  return contract
end

function sn.md.wp_edge.status_snapshot()
  return {
    ok = true,
    source_authority = contract.source_authority,
    replication = contract.replication,
    cache_dependency_count = #contract.cache_dependencies,
  }
end
