local webhook_trigger = webhook
if type(webhook_trigger) ~= "function" then
  webhook_trigger = function(path)
    return { type = "webhook", path = path }
  end
end

triggers = {
  webhook_trigger("/ops-health/history"),
}

function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.ops_health_monitor) ~= "table" then
    require("md/monitor")
  end
end

function main(params)
  ensure_module()
  local limit = params and params.limit or 20
  return {
    ok = true,
    runs = sn.md.ops_health_monitor.history(limit),
  }
end

function cleanup() end

function failed(err)
  error(err)
end
