function before_each()
  sn.memory = {
    get_recent = function(agent_id, session_id, opts)
      return {
        { role = "user", content = agent_id .. ":" .. session_id .. ":" .. tostring(opts.limit) }
      }
    end,
    add = function(agent_id, session_id, role, content)
      return {
        message_id = agent_id .. ":" .. session_id .. ":" .. role,
        content = content,
      }
    end,
  }
end

function test_agent_memory_get_recent_normalizes_limit()
  local result, err = sn.md.agent_memory.get_recent({
    agent_id = "agent-1",
    session_id = "sess-1",
    limit = 500,
  })

  sn.test.eq(err, nil)
  sn.test.len(result, 1)
  sn.test.eq(result[1].content, "agent-1:sess-1:200")
end

function test_agent_memory_append_turn_requires_content()
  local result, err = sn.md.agent_memory.append_turn({
    agent_id = "agent-1",
    session_id = "sess-1",
  })

  sn.test.eq(result, nil)
  sn.test.eq(err, "content is required")
end
