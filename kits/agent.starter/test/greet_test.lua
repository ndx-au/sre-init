local greet = require("greet")

function test_normalize_name()
  assert(greet.normalize_name(nil) == "world")
  assert(greet.normalize_name("   ") == "world")
  assert(greet.normalize_name("  Ada  ") == "Ada")
end

function test_build_greeting()
  assert(greet.build_greeting("") == "Hello, world!")
  assert(greet.build_greeting("Companion") == "Hello, Companion!")
end

function test_validate_note()
  local note, err = greet.validate_note("  Title ", "  Body  ")
  assert(err == nil)
  assert(note.title == "Title")
  assert(note.body == "Body")

  local bad1, err1 = greet.validate_note("   ", "Body")
  assert(bad1 == nil and err1 == "title is required")

  local bad2, err2 = greet.validate_note("Title", "")
  assert(bad2 == nil and err2 == "body is required")
end

function test_sandbox_invariants()
  assert(load == nil and loadstring == nil, "dynamic code loaders must be absent in M7 sandbox")
end
