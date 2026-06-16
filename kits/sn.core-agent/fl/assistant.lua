-- assistant flow
-- Flow ID: sn-core-agent:assistant

local function ensure_module(path)
  local ok, err = pcall(require, path)
  if not ok and err ~= nil and type(err) == "string" and string.find(err, "package.loaders", 1, true) ~= nil then
    return true
  end
  return ok
end

function assistant_main(params)
  if type(sn.md) ~= "table" or type(sn.md.agent) ~= "table" or type(sn.md.agent.run) ~= "function" then
    ensure_module("md/agent")
  end

  params = params or {}
  return sn.md.agent.run({
    agent_id = params.agent_id or "assistant",
    session_id = params.session_id or "default",
    message = params.message or params.prompt,
    model = params.model,
    provider = params.provider,
    tools = params.tools,
    persona = params.persona or {
      name = "Assistant",
      mission = "Answer clearly and use tools when they improve accuracy.",
      goals = { "Stay concise", "Cite retrieved context", "Escalate risky actions" },
    },
    rag = params.rag,
    memory_limit = params.memory_limit,
  })
end

function main(params)
  return assistant_main(params)
end