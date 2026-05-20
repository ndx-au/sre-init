triggers = {
  form = {
    stub = "kf.sn.eg-business-invoice-tracker.invoice",
  }
}

function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.business_invoices) ~= "table" then
    require("md/invoices")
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
  local result, err = sn.md.business_invoices.record(collect_form(ctx))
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
