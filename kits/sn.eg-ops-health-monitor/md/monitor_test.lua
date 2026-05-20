local targets = {}
local runs = {}
local next_target_id = 1
local next_run_id = 1

function before_each()
  targets = {}
  runs = {}
  next_target_id = 1
  next_run_id = 1

  sn.db = {
    query_one = function(sql, params)
      if string.find(sql, "sqlite_master", 1, true) then
        return nil
      end
      if string.find(sql, "COUNT%(%*%) AS total") then
        return { total = #targets }
      end
      if string.find(sql, "SELECT id FROM monitor_targets WHERE url = ?", 1, true) then
        for _, target in ipairs(targets) do
          if target.url == params[1] then
            return { id = target.id }
          end
        end
      end
      return nil
    end,
    exec = function(sql, params)
      if string.find(sql, "INSERT INTO monitor_targets", 1, true) then
        local target = {
          id = next_target_id,
          name = params[1],
          url = params[2],
          expected_status = params[3],
          timeout_seconds = params[4],
          enabled = 1,
        }
        next_target_id = next_target_id + 1
        table.insert(targets, target)
        return { last_insert_id = target.id }
      end
      if string.find(sql, "UPDATE monitor_targets SET", 1, true) then
        for _, target in ipairs(targets) do
          if target.id == params[4] then
            target.name = params[1]
            target.expected_status = params[2]
            target.timeout_seconds = params[3]
            target.enabled = 1
          end
        end
        return { rows_affected = 1 }
      end
      if string.find(sql, "INSERT INTO monitor_runs", 1, true) then
        table.insert(runs, {
          id = next_run_id,
          target_id = params[1],
          target_name = params[2],
          url = params[3],
          expected_status = params[4],
          status_code = params[5],
          ok = params[6],
          error_message = params[7],
          checked_at = "2026-03-11T00:00:00Z",
        })
        next_run_id = next_run_id + 1
        return { last_insert_id = next_run_id - 1 }
      end
      return { rows_affected = 0 }
    end,
    query = function(sql, params)
      if string.find(sql, "FROM monitor_targets t", 1, true) then
        local out = {}
        for _, target in ipairs(targets) do
          local last = nil
          for _, run in ipairs(runs) do
            if run.target_id == target.id then
              last = run
            end
          end
          table.insert(out, {
            id = target.id,
            name = target.name,
            url = target.url,
            expected_status = target.expected_status,
            timeout_seconds = target.timeout_seconds,
            enabled = target.enabled,
            last_ok = last and last.ok or nil,
            last_status_code = last and last.status_code or nil,
            last_error_message = last and last.error_message or nil,
            last_checked_at = last and last.checked_at or nil,
          })
        end
        return out
      end
      if string.find(sql, "FROM monitor_targets", 1, true) then
        return targets
      end
      if string.find(sql, "FROM monitor_runs", 1, true) then
        return runs
      end
      return {}
    end,
  }
  sn.http = {
    get = function(url, opts)
      return { status = 200 }
    end
  }
  sn.time = {
    now = function()
      return "2026-03-11T00:00:00Z"
    end
  }
end

function test_monitor_bootstrap_seeds_default_targets()
  local result = sn.md.ops_health_monitor.bootstrap()

  sn.test.eq(result.seeded, true)
  sn.test.eq(result.total, 2)
end

function test_monitor_run_checks_records_history()
  sn.md.ops_health_monitor.bootstrap()

  local result = sn.md.ops_health_monitor.run_checks()
  local status = sn.md.ops_health_monitor.status()

  sn.test.eq(result.checked, 2)
  sn.test.eq(result.failing, 0)
  sn.test.eq(status.total_targets, 2)
  sn.test.eq(#sn.md.ops_health_monitor.history(10), 2)
end
