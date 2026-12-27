local content = require("content")

function test_normalize_contact()
  local entry = content.normalize_contact({
    name = "  Ada Lovelace  ",
    email = "  ADA@Example.COM ",
    message = "  Hello  ",
  })
  assert(entry.name == "Ada Lovelace", "name should be trimmed")
  assert(entry.email == "ada@example.com", "email should be trimmed and lowercased")
  assert(entry.message == "Hello", "message should be trimmed")
end

function test_validate_contact_paths()
  local ok, err = content.validate_contact({
    name = "Ada",
    email = "ada@example.com",
    message = "Hi",
  })
  assert(ok == true and err == nil, "valid contact should pass")

  local ok2, err2 = content.validate_contact({
    name = "",
    email = "ada@example.com",
    message = "Hi",
  })
  assert(ok2 == false and err2 == "missing_name", "empty name should fail")

  local ok3, err3 = content.validate_contact({
    name = "Ada",
    email = "invalid",
    message = "Hi",
  })
  assert(ok3 == false and err3 == "invalid_email", "bad email should fail")

  local ok4, err4 = content.validate_contact({
    name = "Ada",
    email = "ada@example.com",
    message = "",
  })
  assert(ok4 == false and err4 == "missing_message", "empty message should fail")
end

function test_sandbox_isolation()
  assert(os == nil, "os global must not be exposed in M7 sandbox")
  assert(io == nil, "io global must not be exposed in M7 sandbox")
end
