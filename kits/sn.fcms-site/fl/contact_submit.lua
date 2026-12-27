local content = require("content")

return function(ctx)
  local input = (ctx and ctx.input) or {}
  local entry = content.normalize_contact(input)
  local ok, reason = content.validate_contact(entry)

  if not ok then
    sn.log.warn("contact submission rejected", { reason = reason })
    return {
      accepted = false,
      error = reason,
    }
  end

  sn.db.exec([[
    CREATE TABLE IF NOT EXISTS contact_submissions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      email TEXT NOT NULL,
      message TEXT NOT NULL
    )
  ]])

  sn.db.exec(
    "INSERT INTO contact_submissions (name, email, message) VALUES (?, ?, ?)",
    entry.name,
    entry.email,
    entry.message
  )

  sn.log.info("contact submission stored", { email = entry.email })

  return {
    accepted = true,
    email = entry.email,
  }
end
