function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.wp_preview) ~= "table" then
    require("md/preview_contract")
  end
end

function main(params)
  ensure_module()
  return sn.md.wp_preview.status_snapshot()
end

function cleanup() end

function failed(err)
  error(err)
end

return {
  setup = setup,
  main = main,
  cleanup = cleanup,
  failed = failed,
}
