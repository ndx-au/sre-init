-- Agent orchestration helpers
-- API: sn.md.agent.*

if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.agent = {}

local DEFAULT_MEMORY_LIMIT = 12

local function ai_api()
  if type(sn.ai) ~= "table" or type(sn.ai.chat) ~= "function" then
    return nil, "sn.ai is unavailable"
  end
  return sn.ai
end

local function user_message(params)
  return params.prompt or params.message
end

local function memory_ids(params)
  local agent_id = params.agent_id
  local session_id = params.session_id
  if not agent_id or agent_id == "" or not session_id or session_id == "" then
    return nil, nil, false
  end
  return agent_id, session_id, true
end

local function normalized_memory_limit(value)
  local n = tonumber(value or DEFAULT_MEMORY_LIMIT) or DEFAULT_MEMORY_LIMIT
  if n < 1 then
    return 1
  end
  if n > 200 then
    return 200
  end
  return math.floor(n)
end

local function compose_persona(persona)
  if type(persona) ~= "table" then
    return nil
  end
  if type(sn.md.persona_templates) ~= "table" or type(sn.md.persona_templates.compose) ~= "function" then
    return nil
  end
  return sn.md.persona_templates.compose(persona)
end

local function recent_history(params, use_memory)
  if not use_memory then
    return {}
  end
  if type(sn.md.agent_memory) ~= "table" or type(sn.md.agent_memory.get_recent) ~= "function" then
    return {}
  end

  local history, _ = sn.md.agent_memory.get_recent({
    agent_id = params.agent_id,
    session_id = params.session_id,
    limit = normalized_memory_limit(params.memory_limit),
  })
  if type(history) ~= "table" then
    return {}
  end
  return history
end

local function append_turn(params, use_memory, role, content)
  if not use_memory then
    return
  end
  if type(sn.md.agent_memory) ~= "table" or type(sn.md.agent_memory.append_turn) ~= "function" then
    return
  end
  if not content or content == "" then
    return
  end

  sn.md.agent_memory.append_turn({
    agent_id = params.agent_id,
    session_id = params.session_id,
    role = role,
    content = content,
  })
end

local function rag_context(rag_params, message)
  if type(rag_params) ~= "table" then
    return nil, {}
  end
  if type(sn.rag) ~= "table" or type(sn.rag.search) ~= "function" then
    return nil, {}
  end

  local query = rag_params.query or message
  if not query or query == "" then
    return nil, {}
  end

  local search_params = {
    query = query,
    limit = rag_params.limit or 5,
  }

  local optional_fields = {
    "min_score",
    "tags",
    "source_refs",
    "source_prefixes",
    "modalities",
    "updated_after",
    "updated_before",
    "project_scope",
    "agent_scope",
  }
  for i = 1, #optional_fields do
    local key = optional_fields[i]
    if rag_params[key] ~= nil then
      search_params[key] = rag_params[key]
    end
  end

  local resp = sn.rag.search(search_params)
  if type(resp) ~= "table" then
    return nil, {}
  end

  local chunks = {}
  local citations = {}
  for _, item in ipairs(resp.results or {}) do
    local citation = item.citation or item.source_ref or item.document_id or "unknown"
    citations[#citations + 1] = citation
    local title = item.title or item.document_id or citation
    chunks[#chunks + 1] = "[" .. citation .. "] " .. title .. "\n" .. (item.content or "")
  end

  if #chunks == 0 then
    return nil, citations
  end
  return table.concat(chunks, "\n\n"), citations
end

local function build_messages(params, use_memory)
  local messages = {}
  local persona_text = compose_persona(params.persona)
  if persona_text and persona_text ~= "" then
    messages[#messages + 1] = { role = "system", content = persona_text }
  end

  local rag_text, citations = rag_context(params.rag, user_message(params))
  if rag_text and rag_text ~= "" then
    messages[#messages + 1] = {
      role = "system",
      content = "Retrieved context:\n" .. rag_text,
    }
  end

  local history = recent_history(params, use_memory)
  for i = 1, #history do
    messages[#messages + 1] = history[i]
  end

  local content = user_message(params)
  messages[#messages + 1] = { role = "user", content = content }

  return messages, citations
end

function sn.md.agent.run(params)
  params = params or {}

  local ai, err = ai_api()
  if not ai then
    return nil, err
  end

  local content = user_message(params)
  if not content or content == "" then
    return nil, "prompt or message is required"
  end

  local _, _, use_memory = memory_ids(params)
  local messages, citations = build_messages(params, use_memory)

  append_turn(params, use_memory, "user", content)

  local chat_params = {
    messages = messages,
    model = params.model,
    provider = params.provider,
    tools = params.tools,
    temperature = params.temperature,
    max_tokens = params.max_tokens,
    system = params.system,
  }

  local resp, chat_err = ai.chat(chat_params)
  if chat_err then
    return nil, chat_err
  end
  if type(resp) ~= "table" then
    return nil, "empty ai reply"
  end

  local reply = ""
  if type(resp.message) == "table" and type(resp.message.content) == "string" then
    reply = resp.message.content
  end
  if reply == "" then
    return nil, "empty ai reply"
  end

  append_turn(params, use_memory, "assistant", reply)

  local result = {
    ok = true,
    reply = reply,
  }
  if resp.usage ~= nil then
    result.usage = resp.usage
  end
  if resp.model ~= nil and resp.model ~= "" then
    result.model = resp.model
  end
  if #citations > 0 then
    result.rag_hits = citations
  end

  return result
end