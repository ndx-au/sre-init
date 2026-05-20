local webhook_trigger = webhook
if type(webhook_trigger) ~= "function" then
  webhook_trigger = function(path)
    return { type = "webhook", path = path }
  end
end

triggers = {
  webhook_trigger("/ops-health/status"),
}

function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.ops_health_monitor) ~= "table" then
    require("md/monitor")
  end
end

function main(params)
  ensure_module()
  return sn.md.ops_health_monitor.status()
end

function cleanup() end

function failed(err)
  error(err)
end
