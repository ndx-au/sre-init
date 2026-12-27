local greet = require("greet")

local function ensure_schema()
  sn.db.exec([[
    CREATE TABLE IF NOT EXISTS notes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      tags_json TEXT NOT NULL
    )
  ]])
end

return function(ctx)
  local input = ctx.input or {}
  local action = input.action or "add"

  ensure_schema()

  if action == "list" then
    local rows = sn.db.query("SELECT id, title, body, tags_json FROM notes ORDER BY id ASC")
    local notes = {}
    for i = 1, #rows do
      local row = rows[i]
      notes[i] = {
        id = row.id,
        title = row.title,
        body = row.body,
        tags = sn.json.decode(row.tags_json),
      }
    end
    sn.log.info("agent.starter.record_note.list", { count = #notes })
    return {
      ok = true,
      count = #notes,
      notes = sn.json.array(notes),
    }
  end

  if action ~= "add" then
    return {
      ok = false,
      error = "unsupported action: " .. tostring(action),
    }
  end

  local note, err = greet.validate_note(input.title, input.body)
  if not note then
    return {
      ok = false,
      error = err,
    }
  end

  local tags = {}
  if type(input.tags) == "table" then
    for i = 1, #input.tags do
      if type(input.tags[i]) == "string" and input.tags[i] ~= "" then
        tags[#tags + 1] = input.tags[i]
      end
    end
  end
  local encoded_tags = sn.json.encode(sn.json.array(tags))

  local res = sn.db.exec(
    "INSERT INTO notes (title, body, tags_json) VALUES (?, ?, ?)",
    note.title,
    note.body,
    encoded_tags
  )

  sn.log.info("agent.starter.record_note.add", {
    id = res.last_insert_id,
    title = note.title,
  })

  return {
    ok = true,
    id = res.last_insert_id,
    title = note.title,
    body = note.body,
    tags = sn.json.array(tags),
  }
end
