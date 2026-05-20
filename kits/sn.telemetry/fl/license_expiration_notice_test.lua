function test_license_expiration_notice_returns_stub_notification()
  local result = main({
    event_payload = {
      license_id = "lic_test123",
      license_tier = "free",
      grace_started_at = "2026-03-12T00:00:00Z",
      grace_deadline = "2026-03-14T00:00:00Z",
      remaining_hours = 48,
      reason = "license revoked",
    }
  })

  sn.test.eq(result.ok, true)
  sn.test.eq(result.event, "sentinel.license.expiration")
  sn.test.eq(result.notification.configured, false)
  sn.test.eq(result.notification.notice.license_id, "lic_test123")
end
