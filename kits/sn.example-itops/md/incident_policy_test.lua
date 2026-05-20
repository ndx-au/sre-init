function test_incident_policy_marks_database_issue_sev1()
  local result = sn.md.incident_policy.classify({
    text = "production database outage"
  })

  sn.test.eq(result.severity, "sev1")
  sn.test.eq(result.page, true)
end
