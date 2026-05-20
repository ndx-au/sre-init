function before_each()
  sn.http = {
    get = function(url, opts)
      return { status = 200, body = url, headers = opts.headers }
    end,
    post = function(url, body, opts)
      return { status = 202, body = body, headers = opts.headers, url = url }
    end,
  }
  sn.json = {
    enc = function(value)
      return "encoded:" .. value.message
    end
  }
end

function test_http_json_get_defaults_to_json_headers()
  local result, err = sn.cn.http_json.call({
    url = "https://example.test/status"
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.status, 200)
  sn.test.eq(result.headers["content-type"], "application/json")
end

function test_http_json_post_encodes_table_body()
  local result, err = sn.cn.http_json.call({
    method = "POST",
    url = "https://example.test/tasks",
    body = { message = "deploy" },
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.status, 202)
  sn.test.eq(result.body, "encoded:deploy")
end
