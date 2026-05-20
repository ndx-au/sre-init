local entries = {}
local next_id = 1

local function clone_entries()
  local out = {}
  for i = #entries, 1, -1 do
    local entry = entries[i]
    table.insert(out, {
      id = entry.id,
      name = entry.name,
      email = entry.email,
      rating = entry.rating,
      area = entry.area,
      message = entry.message,
      dominant_theme = entry.dominant_theme,
      created_at = entry.created_at,
    })
  end
  return out
end

function before_each()
  entries = {}
  next_id = 1

  sn.sleep = function() end
  sn.db = {
    exec = function(sql, params)
      if string.find(sql, "INSERT INTO feedback_entries", 1, true) then
        local entry = {
          id = next_id,
          name = params[1],
          email = params[2],
          rating = params[3],
          area = params[4],
          message = params[5],
          dominant_theme = params[6],
          created_at = "2026-03-11T00:00:00Z",
        }
        next_id = next_id + 1
        table.insert(entries, entry)
        return { last_insert_id = entry.id }
      end
      return { rows_affected = 0 }
    end,
    query = function(sql)
      if string.find(sql, "FROM feedback_entries", 1, true) then
        return clone_entries()
      end
      return {}
    end,
  }
end

function test_feedback_submit_scores_ui_theme()
  local result, err = sn.md.feedback_summary.submit({
    name = "Morgan",
    email = "morgan@example.com",
    rating = 4,
    area = "dashboard",
    message = "The dashboard UI layout and editor design need clearer structure.",
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.action, "created")
  sn.test.eq(result.dominant_theme, "ui")
  sn.test.eq(result.summary.total_entries, 1)
end

function test_feedback_status_builds_summary()
  sn.md.feedback_summary.submit({
    name = "Morgan",
    email = "morgan@example.com",
    rating = 5,
    area = "dashboard",
    message = "The dashboard UI is great.",
  })
  sn.md.feedback_summary.submit({
    name = "Casey",
    email = "casey@example.com",
    rating = 3,
    area = "automation",
    message = "The workflow automation needs better docs.",
  })

  local status = sn.md.feedback_summary.status()

  sn.test.eq(status.ok, true)
  sn.test.eq(status.total_entries, 2)
  sn.test.eq(status.top_theme, "workflow")
  sn.test.contains(status.headline, "2 feedback entries")
end
