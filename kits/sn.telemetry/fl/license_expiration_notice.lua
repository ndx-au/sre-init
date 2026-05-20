if type(event) == "function" then
  triggers = {
    event("sentinel.license.expiration"),
  }
end

local function build_notice(params)
  params = params or {}
  local payload = params.event_payload or {}

  return {
    license_id = payload.license_id,
    license_tier = payload.license_tier,
    license_type = payload.license_type,
    grace_started_at = payload.grace_started_at,
    grace_deadline = payload.grace_deadline,
    remaining_hours = payload.remaining_hours,
    reason = payload.reason,
    harness_version = payload.harness_version,
  }
end

local function send_email_stub(notice)
  -- TODO: replace with an actual email connector call, for example:
  -- sn.cn.email.send({
  --   to = "ops@example.com",
  --   subject = "Sentinel license grace period started",
  --   text = sn.json.enc(notice),
  -- })
  return {
    configured = false,
    transport = "stub",
    notice = notice,
  }
end

local function log_warning(message)
  if type(ctx) == "table" and type(ctx.log) == "function" then
    ctx.log("warn", message)
  end
end

function main(params)
  local notice = build_notice(params)
  log_warning("sn.telemetry received sentinel.license.expiration")

  return {
    ok = true,
    event = "sentinel.license.expiration",
    notification = send_email_stub(notice),
  }
end

function failed(err)
  error(err)
end
