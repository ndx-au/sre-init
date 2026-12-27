local greet = require("greet")

return function(ctx)
  local input = ctx.input or {}
  local name = greet.normalize_name(input.name)
  local message = greet.build_greeting(name)

  sn.log.info("agent.starter.hello", { name = name })

  return {
    ok = true,
    name = name,
    greeting = message,
  }
end
