-- Agent memory helpers
-- API: sn.md.agent_memory.*

if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.agent_memory = {}

local function memory_api()
  if type(sn.memory) ~= "table" or type(sn.memory.get_recent) ~= "function" or type(sn.memory.add) ~= "function" then
    return nil, "sn.memory is unavailable"
  end
  return sn.memory
end

local function normalized_limit(value, fallback)
  local n = tonumber(value or fallback or 10) or 10
  if n < 1 then
    return 1
  end
  if n > 200 then
    return 200
  end
  return math.floor(n)
end

function sn.md.agent_memory.get_recent(params)
  params = params or {}

  local memory, err = memory_api()
  if not memory then
    return nil, err
  end

  local agent_id = params.agent_id
  local session_id = params.session_id
  if not agent_id or agent_id == "" then
    return nil, "agent_id is required"
  end
  if not session_id or session_id == "" then
    return nil, "session_id is required"
  end

  return memory.get_recent(agent_id, session_id, {
    limit = normalized_limit(params.limit, 12)
  })
end

function sn.md.agent_memory.append_turn(params)
  params = params or {}

  local memory, err = memory_api()
  if not memory then
    return nil, err
  end

  local agent_id = params.agent_id
  local session_id = params.session_id
  local role = params.role or "user"
  local content = params.content

  if not agent_id or agent_id == "" then
    return nil, "agent_id is required"
  end
  if not session_id or session_id == "" then
    return nil, "session_id is required"
  end
  if not content or content == "" then
    return nil, "content is required"
  end

  return memory.add(agent_id, session_id, role, content)
end
