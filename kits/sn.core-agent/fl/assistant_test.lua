local run_calls = {}

function before_each()
  run_calls = {}
  sn.md.agent = {
    run = function(opts)
      run_calls[#run_calls + 1] = opts
      return { ok = true, reply = "delegated" }
    end,
  }
end

function test_assistant_delegates_to_agent_module()
  local result, err = assistant_main({
    message = "hello",
    agent_id = "bot",
    session_id = "s1",
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.reply, "delegated")
  sn.test.len(run_calls, 1)
  sn.test.eq(run_calls[1].message, "hello")
  sn.test.eq(run_calls[1].agent_id, "bot")
  sn.test.eq(run_calls[1].session_id, "s1")
  sn.test.eq(run_calls[1].persona.name, "Assistant")
end