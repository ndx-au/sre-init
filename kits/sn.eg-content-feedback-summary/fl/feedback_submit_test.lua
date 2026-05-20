function before_each()
  sn.md = sn.md or {}
  sn.md.feedback_summary = {
    submit = function(params)
      return {
        ok = true,
        dominant_theme = "ui",
        email = params.email,
      }, nil
    end
  }
end

function test_feedback_submit_routes_form_payload()
  local result = run({
    form = {
      email = "morgan@example.com",
    }
  })

  sn.test.eq(result.ok, true)
  sn.test.eq(result.dominant_theme, "ui")
  sn.test.eq(result.email, "morgan@example.com")
end
