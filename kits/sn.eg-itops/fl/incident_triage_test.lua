function before_each()
  sn.md = sn.md or {}
  sn.md.incident_policy = {
    classify = function()
      return { severity = "sev1", page = true }
    end
  }
  sn.rag = {
    search = function()
      return {
        results = {
          { citation = "runbooks/db-outage.md#L1" }
        }
      }
    end
  }
end

function test_incident_triage_returns_runbook()
  local result, err = main({
    text = "production database outage"
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.severity, "sev1")
  sn.test.eq(result.runbook, "runbooks/db-outage.md#L1")
end
