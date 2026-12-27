local health = require("health")

function test_classify_healthy_and_degraded()
  assert(health.classify(200) == "healthy", "200 should be healthy")
  assert(health.classify(204) == "healthy", "204 should be healthy")
  assert(health.classify(503) == "degraded", "503 should be degraded")
  assert(health.classify(nil) == "degraded", "nil should be degraded")
end

function test_build_record()
  local ok = health.build_record("https://status.example.com/health", 200)
  assert(ok.healthy == true, "expected healthy=true")
  assert(ok.state == "healthy", "expected state=healthy")
  assert(ok.status == 200, "expected status=200")

  local bad = health.build_record("https://status.example.com/degraded", 503)
  assert(bad.healthy == false, "expected healthy=false")
  assert(bad.state == "degraded", "expected state=degraded")
end

function test_sandbox_isolation()
  assert(os == nil, "os global must not be exposed in M7 sandbox")
  assert(io == nil, "io global must not be exposed in M7 sandbox")
end
