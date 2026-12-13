function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.wp_edge) ~= "table" then
    require("md/edge_contract")
  end
end

function main(params)
  ensure_module()
  return sn.md.wp_edge.status_snapshot()
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_status = main end

return {
  setup = setup,
  main = main,
  cleanup = cleanup,
  failed = failed,
}
