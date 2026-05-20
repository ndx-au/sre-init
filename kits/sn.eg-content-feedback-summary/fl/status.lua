local webhook_trigger = webhook
if type(webhook_trigger) ~= "function" then
  webhook_trigger = function(path)
    return { type = "webhook", path = path }
  end
end

triggers = {
  webhook_trigger("/content-feedback/status"),
}

function setup() end

local function ensure_module()
  if type(sn.md) ~= "table" or type(sn.md.feedback_summary) ~= "table" then
    require("md/feedback")
  end
end

function main(params)
  ensure_module()
  return sn.md.feedback_summary.status()
end

function cleanup() end

function failed(err)
  error(err)
end
