-- webhook_receiver flow
-- Flow ID: sn-core-agent:webhook_receiver

local function first_non_empty(...)
  local values = {...}
  for i = 1, #values do
    if values[i] ~= nil and values[i] ~= "" then
      return values[i]
    end
  end
  return nil
end

function main(params)
  params = params or {}
  local payload = params.payload or {}

  local event_type = first_non_empty(params.event_type, payload.event_type, payload.type, "message")
  local peer_id = first_non_empty(params.peer_id, payload.peer_id, payload.user_id, payload.sender_id)
  local content = first_non_empty(params.content, payload.content, payload.text, payload.body)

  if not peer_id then
    return nil, "peer_id is required"
  end
  if not content then
    return nil, "content is required"
  end

  return {
    accepted = true,
    event_type = event_type,
    peer_id = peer_id,
    session_id = first_non_empty(params.session_id, payload.session_id, peer_id),
    route = first_non_empty(params.route, payload.route, "default"),
    memory_seed = {
      role = "user",
      content = content,
    },
  }
end
