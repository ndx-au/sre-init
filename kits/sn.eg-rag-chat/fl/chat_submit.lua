triggers = {
  form = {
    stub = "kf.sn.eg-rag-chat.chat",
  }
}

function setup() end

local AGENT_ID = "eg-rag-chat-agent"

local function ensure_string(value, fallback)
  if type(value) == "string" and value ~= "" then
    return value
  end
  return fallback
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

local function normalize_messages(items)
  local messages = {}
  for _, item in ipairs(items or {}) do
    if type(item) == "table" and type(item.role) == "string" and type(item.content) == "string" and item.content ~= "" then
      table.insert(messages, {
        role = item.role,
        content = item.content,
      })
    end
  end
  return messages
end

local function build_fallback_reply(message)
  local text = string.lower(message or "")
  if string.find(text, "memory", 1, true) then
    return "This app stores the conversation in sn.memory so later turns can reuse context."
  end
  if string.find(text, "rag", 1, true) then
    return "This example uses sn.rag.search to pull retrieved context into the answer path."
  end
  if string.find(text, "test", 1, true) or string.find(text, "regression", 1, true) then
    return "This app tests forms, retrieval, AI invocation, and session memory in one path."
  end
  return "I can answer with retrieved Sentinel context when the RAG runtime has indexed content."
end

local function recent_history(session_id)
  if not (sn.memory and sn.memory.get_recent) then
    return {}
  end
  local recent, err = sn.memory.get_recent(AGENT_ID, session_id, { limit = 8 })
  if err ~= nil or type(recent) ~= "table" then
    return {}
  end
  return normalize_messages(recent)
end

local function add_turn(session_id, role, content)
  if not (sn.memory and sn.memory.add) then
    return false, "sn.memory unavailable"
  end
  return sn.memory.add(AGENT_ID, session_id, role, content)
end

local function rag_context(message)
  if not (sn.rag and sn.rag.search) then
    return nil, {}, "sn.rag unavailable"
  end
  local ok, resp = pcall(sn.rag.search, {
    query = message,
    limit = 4,
  })
  if not ok or type(resp) ~= "table" then
    return nil, {}, resp
  end
  local chunks = {}
  local citations = {}
  for _, item in ipairs(resp.results or {}) do
    local citation = item.citation or item.source_ref or item.document_id or "unknown"
    table.insert(citations, citation)
    local title = item.title or item.document_id or citation
    table.insert(chunks, "[" .. citation .. "] " .. title .. "\n" .. (item.content or ""))
  end
  return table.concat(chunks, "\n\n"), citations, nil
end

local function maybe_ai_reply(messages)
  if not (sn.ai and sn.ai.chat) then
    return nil, "sn.ai unavailable"
  end
  local ok, resp = pcall(sn.ai.chat, {
    messages = messages,
    temperature = 0.2,
  })
  if not ok then
    return nil, resp
  end
  if resp and resp.message and type(resp.message.content) == "string" and resp.message.content ~= "" then
    return resp, nil
  end
  return nil, "empty ai reply"
end

local function format_cost(cents, available)
  if not available then
    return nil
  end
  local value = tonumber(cents or 0) or 0
  return string.format("$%.4f", value / 100.0)
end

function run(ctx)
  local form = collect_form(ctx)
  local session_id = ensure_string(form.session_id, "rag-chat")
  local user_message = ensure_string(form.user_message, "How do I start the dashboard against a specific harness?")

  add_turn(session_id, "user", user_message)
  local retrieved_context, citations, rag_err = rag_context(user_message)

  local history = recent_history(session_id)
  local messages = {
    {
      role = "system",
      content = "You are Sentinel's example RAG chat demo. Answer using the retrieved context when present, be concise, and mention when context is insufficient.",
    }
  }
  if retrieved_context and retrieved_context ~= "" then
    table.insert(messages, {
      role = "system",
      content = "Retrieved context:\n" .. retrieved_context,
    })
  end
  for _, item in ipairs(history) do
    table.insert(messages, item)
  end

  local ai_resp, ai_err = maybe_ai_reply(messages)
  local used_ai = ai_resp ~= nil
  local ai_usage = nil
  local ai_model = nil
  local reply = nil
  if ai_resp == nil then
    reply = build_fallback_reply(user_message)
  else
    ai_usage = ai_resp.usage
    ai_model = ai_resp.model
    reply = ai_resp.message and ai_resp.message.content or ""
  end

  add_turn(session_id, "assistant", reply)

  local transcript = recent_history(session_id)
  local memory_status = nil
  if sn.memory and sn.memory.status then
    memory_status = sn.memory.status(AGENT_ID, session_id)
  end

  return {
    ok = true,
    session_id = session_id,
    user_message = user_message,
    reply = reply,
    used_ai = used_ai,
    ai_error = ai_err,
    rag_error = rag_err,
    ai_model = ai_model,
    ai_usage = ai_usage,
    token_cost = ai_usage and format_cost(ai_usage.estimated_cost_cents, ai_usage.cost_available) or nil,
    citations = citations,
    retrieval_count = #citations,
    transcript = transcript,
    transcript_count = #transcript,
    memory_status = memory_status,
  }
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
