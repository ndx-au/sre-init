local webhook_trigger = webhook
if type(webhook_trigger) ~= "function" then
  webhook_trigger = function(path)
    return { type = "webhook", path = path }
  end
end

triggers = {
  webhook_trigger("/business-invoices/status"),
}

function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.business_invoices) ~= "table" then
    require("md/invoices")
  end
end

function main(params)
  ensure_module()
  return sn.md.business_invoices.status()
end

function cleanup() end

function failed(err)
  error(err)
end
