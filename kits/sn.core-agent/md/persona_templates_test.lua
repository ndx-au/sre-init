function test_persona_templates_compose_renders_sections()
  local prompt = sn.md.persona_templates.compose({
    name = "Support Agent",
    mission = "Close tickets with clear next steps.",
    goals = { "Answer quickly", "Escalate risky changes" },
    guardrails = { "Do not guess account data" },
  })

  sn.test.contains(prompt, "You are Support Agent.")
  sn.test.contains(prompt, "Mission: Close tickets with clear next steps.")
  sn.test.contains(prompt, "- Answer quickly")
  sn.test.contains(prompt, "- Do not guess account data")
end
