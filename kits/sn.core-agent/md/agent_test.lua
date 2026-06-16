local chat_calls = {}
local memory_writes = {}

function before_each()
  chat_calls = {}
  memory_writes = {}

  sn.ai = {
    chat = function(opts)
      chat_calls[#chat_calls + 1] = opts
      return {
        message = { role = "assistant", content = "mock-reply" },
        model = opts.model or "mock-model",
        usage = { tokens = 42 },
      }
    end,
  }

  sn.memory = {
    get_recent = function(agent_id, session_id, opts)
      return {
        { role = "user", content = "prior:" .. agent_id .. ":" .. session_id },
      }
    end,
    add = function(agent_id, session_id, role, content)
      memory_writes[#memory_writes + 1] = {
        agent_id = agent_id,
        session_id = session_id,
        role = role,
        content = content,
      }
      return { message_id = "m1" }
    end,
  }

  sn.rag = {
    search = function(opts)
      return {
        results = {
          {
            citation = "doc-1",
            title = "Runbook",
            content = "Restart the service.",
          },
        },
      }
    end,
  }

  sn.md.persona_templates = {
    compose = function(opts)
      return "PERSONA:" .. (opts.name or "")
    end,
  }

  sn.md.agent_memory = {
    get_recent = function(opts)
      return {
        { role = "user", content = "history:" .. opts.agent_id },
      }
    end,
    append_turn = function(opts)
      memory_writes[#memory_writes + 1] = opts
      return { message_id = "turn" }
    end,
  }
end

function test_agent_run_requires_message()
  local result, err = sn.md.agent.run({ agent_id = "a1", session_id = "s1" })

  sn.test.eq(result, nil)
  sn.test.eq(err, "prompt or message is required")
end

function test_agent_run_fails_when_ai_unavailable()
  sn.ai = nil

  local result, err = sn.md.agent.run({ message = "hello" })

  sn.test.eq(result, nil)
  sn.test.eq(err, "sn.ai is unavailable")
end

function test_agent_run_composes_persona_memory_rag_and_chat()
  local result, err = sn.md.agent.run({
    agent_id = "agent-1",
    session_id = "sess-1",
    message = "What should I do?",
    model = "claude-sonnet-4",
    persona = { name = "Ops Agent" },
    rag = { limit = 3 },
    tools = { { name = "status" } },
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.ok, true)
  sn.test.eq(result.reply, "mock-reply")
  sn.test.eq(result.model, "claude-sonnet-4")
  sn.test.len(result.rag_hits, 1)
  sn.test.eq(result.rag_hits[1], "doc-1")

  sn.test.len(chat_calls, 1)
  local messages = chat_calls[1].messages
  sn.test.eq(messages[1].content, "PERSONA:Ops Agent")
  sn.test.eq(string.find(messages[2].content, "Retrieved context:", 1, true) ~= nil, true)
  sn.test.eq(messages[3].content, "history:agent-1")
  sn.test.eq(messages[4].role, "user")
  sn.test.eq(messages[4].content, "What should I do?")

  sn.test.len(memory_writes, 2)
  sn.test.eq(memory_writes[1].role, "user")
  sn.test.eq(memory_writes[2].role, "assistant")
end

function test_agent_run_degrades_without_memory_or_rag()
  sn.md.agent_memory = nil
  sn.rag = nil

  local result, err = sn.md.agent.run({
    message = "plain turn",
    persona = { name = "Solo" },
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.reply, "mock-reply")
  sn.test.eq(result.rag_hits, nil)
  sn.test.len(memory_writes, 0)
  sn.test.len(chat_calls[1].messages, 2)
end

function test_agent_run_propagates_chat_errors()
  sn.ai.chat = function()
    return nil, "sn.ai is disabled"
  end

  local result, err = sn.md.agent.run({ message = "hello" })

  sn.test.eq(result, nil)
  sn.test.eq(err, "sn.ai is disabled")
end