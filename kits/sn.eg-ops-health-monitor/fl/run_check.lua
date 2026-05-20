local cron_trigger = cron
if type(cron_trigger) ~= "function" then
  cron_trigger = function(spec)
    return { type = "cron", spec = spec }
  end
end

local webhook_trigger = webhook
if type(webhook_trigger) ~= "function" then
  webhook_trigger = function(path)
    return { type = "webhook", path = path }
  end
end

triggers = {
  cron_trigger("*/2 * * * *"),
  webhook_trigger("/ops-health/run-check"),
}

function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.ops_health_monitor) ~= "table" then
    require("md/monitor")
  end
end

function main(params)
  ensure_module()
  local result = sn.md.ops_health_monitor.run_checks()
  ctx.log("info", "ops health checks completed")
  return result
end

function cleanup() end

function failed(err)
  error(err)
end
