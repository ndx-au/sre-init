triggers = {
  form = {
    stub = "kf.sn.eg-sales-lead-capture.capture",
  }
}

function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.sales_leads) ~= "table" then
    require("md/leads")
  end
end

local function collect_form(ctx)
  if type(ctx) ~= "table" then
    return {}
  end
  if type(ctx.form) == "table" then
    return ctx.form
  end
  if type(ctx.data) == "table" then
    return ctx.data
  end
  return {}
end

function run(ctx)
  ensure_module()
  local result, err = sn.md.sales_leads.capture(collect_form(ctx))
  if err ~= nil then
    return { ok = false, error = err }
  end
  return result
end

function cleanup() end

function failed(err)
  error(err)
end

return {
  triggers = triggers,
  setup = setup,
  run = run,
  cleanup = cleanup,
  failed = failed,
}
