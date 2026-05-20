function test_webhook_receiver_normalizes_payload()
  local result, err = main({
    payload = {
      sender_id = "user-42",
      text = "Need help with a deploy",
      type = "slack.message",
    }
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.accepted, true)
  sn.test.eq(result.peer_id, "user-42")
  sn.test.eq(result.session_id, "user-42")
  sn.test.eq(result.event_type, "slack.message")
  sn.test.eq(result.memory_seed.content, "Need help with a deploy")
end

function test_webhook_receiver_requires_peer()
  local result, err = main({
    payload = {
      text = "hello",
    }
  })

  sn.test.eq(result, nil)
  sn.test.eq(err, "peer_id is required")
end
