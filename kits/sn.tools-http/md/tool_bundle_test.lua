function before_each()
  sn.cn = sn.cn or {}
  sn.cn.http_json = {
    call = function(params)
      return {
        ok = true,
        url = params.url,
        method = params.method,
      }
    end
  }
end

function test_tool_bundle_returns_valid_tool_shape()
  local tool = sn.md.tool_bundle.http_json_tool({
    name = "deploy_lookup",
    description = "Looks up deployment status",
  })

  sn.test.eq(tool.name, "deploy_lookup")
  sn.test.eq(tool.description, "Looks up deployment status")
  sn.test.type(tool.parameters, "table")
  sn.test.type(tool.target, "function")
end

function test_tool_bundle_target_executes_connector()
  local tool = sn.md.tool_bundle.http_json_tool()
  local result, err = tool.target({
    url = "https://example.test/deploys/1",
    method = "GET",
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.url, "https://example.test/deploys/1")
  sn.test.eq(result.method, "GET")
end
