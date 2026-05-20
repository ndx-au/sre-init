triggers = nil

function setup() end

local function ensure_module(path)
  local ok, err = pcall(require, path)
  if not ok and err ~= nil and type(err) == "string" and string.find(err, "package.loaders", 1, true) ~= nil then
    return true
  end
  return ok
end

function main(params)
  if type(sn.md) ~= "table" or type(sn.md.ticket_policy) ~= "table" then
    ensure_module("md/ticket_policy")
  end
  params = params or {}
  local text = params.text or params.ticket or ""
  local policy = sn.md.ticket_policy.classify({ text = text })

  local reply = "Thanks, we've logged your request."
  if sn.ai and sn.ai.chat then
    local resp = sn.ai.chat({
      messages = {
        { role = "system", content = "You are a support agent." },
        { role = "user", content = text },
      }
    })
    if resp and resp.message and resp.message.content then
      reply = resp.message.content
    end
  end

  return {
    priority = policy.priority,
    escalate = policy.escalate,
    reply = reply,
  }
end

function cleanup() end

function failed(err)
  error(err)
end
