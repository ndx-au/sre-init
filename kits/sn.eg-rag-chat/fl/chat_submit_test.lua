local stored = {}

function before_each()
  stored = {}
  sn.memory = {
    add = function(agent_id, session_id, role, content)
      stored[session_id] = stored[session_id] or {}
      table.insert(stored[session_id], {
        role = role,
        content = content,
      })
      return {
        agent_id = agent_id,
        session_id = session_id,
        role = role,
        content = content,
      }, nil
    end,
    get_recent = function(_, session_id)
      return stored[session_id] or {}, nil
    end,
    status = function(agent_id, session_id)
      return {
        exists = true,
        agent_id = agent_id,
        session_id = session_id,
        message_count = #(stored[session_id] or {}),
      }, nil
    end,
  }
  sn.rag = {
    search = function(payload)
      sn.test.eq(payload.query, "What does this app test?")
      return {
        results = {
          {
            title = "CLI Reference",
            source_ref = "docs/04-cli.md",
            citation = "docs/04-cli.md#dash",
            content = "Start the dashboard with sentinel dash localhost:8085.",
          }
        },
      }
    end
  }
  sn.ai = {
    chat = function(payload)
      sn.test.eq(payload.messages[#payload.messages].content, "What does this app test?")
      return {
        message = {
          content = "It tests retrieval-backed chat over kit forms.",
        }
      }
    end
  }
end

function test_chat_submit_uses_ai_and_memory()
  local result = run({
    form = {
      session_id = "demo-1",
      user_message = "What does this app test?",
    }
  })

  assert(result.ok == true)
  assert(result.used_ai == true)
  assert(result.reply == "It tests retrieval-backed chat over kit forms.")
  assert(result.retrieval_count == 1)
  assert(result.transcript_count == 2)
  assert(result.memory_status.message_count == 2)
end

function test_chat_submit_falls_back_when_ai_missing()
  sn.ai = nil

  local result = run({
    form = {
      session_id = "demo-2",
      user_message = "What regression tests run here?",
    }
  })

  assert(result.ok == true)
  assert(result.used_ai == false)
  assert(string.find(result.reply, "tests", 1, true) ~= nil)
  assert(result.transcript_count == 2)
end
