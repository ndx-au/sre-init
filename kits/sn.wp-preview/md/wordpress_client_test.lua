local last_get_url = nil
local last_get_opts = nil
local mock_response = nil

function before_each()
  last_get_url = nil
  last_get_opts = nil
  mock_response = {
    status = 200,
    body = "[]",
    headers = {
      ["X-WP-Total"] = "42",
      ["X-WP-TotalPages"] = "5",
    },
  }

  sn.http = {
    get = function(url, opts)
      last_get_url = url
      last_get_opts = opts
      return mock_response
    end,
  }
  sn.json = {
    dec = function(s)
      if s == "[]" then return {} end
      if s == "null" then return nil end
      return { decoded = true, raw = s }
    end,
  }
end

-- Base64 encoding

function test_base64_encode_empty()
  local enc = sn.md.wp_client._base64_encode("")
  sn.test.eq(enc, "")
end

function test_base64_encode_hello()
  -- "Hello" -> "SGVsbG8="
  local enc = sn.md.wp_client._base64_encode("Hello")
  sn.test.eq(enc, "SGVsbG8=")
end

function test_base64_encode_credentials()
  -- "admin:secret123" -> "YWRtaW46c2VjcmV0MTIz"
  local enc = sn.md.wp_client._base64_encode("admin:secret123")
  sn.test.eq(enc, "YWRtaW46c2VjcmV0MTIz")
end

function test_base64_encode_padding_two()
  -- "a" -> "YQ=="
  local enc = sn.md.wp_client._base64_encode("a")
  sn.test.eq(enc, "YQ==")
end

function test_base64_encode_padding_one()
  -- "ab" -> "YWI="
  local enc = sn.md.wp_client._base64_encode("ab")
  sn.test.eq(enc, "YWI=")
end

-- Client creation

function test_new_sets_base_url()
  local client = sn.md.wp_client.new({
    base_url = "http://127.0.0.1:8800",
    username = "admin",
    app_password = "xxxx",
  })

  -- Verify auth header is set by making a call and inspecting
  client:status()
  sn.test.eq(last_get_opts.headers["Authorization"] ~= nil, true)
  sn.test.eq(last_get_opts.headers["Accept"], "application/json")
end

function test_new_basic_auth_header()
  local client = sn.md.wp_client.new({
    base_url = "http://localhost",
    username = "admin",
    app_password = "secret123",
  })

  client:status()
  local expected = "Basic " .. sn.md.wp_client._base64_encode("admin:secret123")
  sn.test.eq(last_get_opts.headers["Authorization"], expected)
end

function test_new_defaults_empty_strings()
  local client = sn.md.wp_client.new({})
  client:status()
  -- Should not error; auth header is "Basic " + base64(":")
  local expected = "Basic " .. sn.md.wp_client._base64_encode(":")
  sn.test.eq(last_get_opts.headers["Authorization"], expected)
end

-- URL construction

function test_status_url()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:status()
  sn.test.eq(last_get_url, "http://wp.test/wp-json/sn-wp/v1/status")
end

function test_fetch_posts_url_with_defaults()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:fetch_posts()
  -- Sorted params: page=1&per_page=100
  sn.test.eq(last_get_url, "http://wp.test/wp-json/wp/v2/posts?page=1&per_page=100")
end

function test_fetch_posts_url_with_opts()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:fetch_posts({ page = 2, per_page = 10, status = "draft" })
  -- Sorted: page, per_page, status
  sn.test.eq(
    last_get_url,
    "http://wp.test/wp-json/wp/v2/posts?page=2&per_page=10&status=draft"
  )
end

function test_fetch_single_post_url()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:fetch_post(42)
  sn.test.eq(last_get_url, "http://wp.test/wp-json/wp/v2/posts/42")
end

function test_fetch_page_url()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:fetch_page(7)
  sn.test.eq(last_get_url, "http://wp.test/wp-json/wp/v2/pages/7")
end

function test_fetch_media_item_url()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:fetch_media_item(99)
  sn.test.eq(last_get_url, "http://wp.test/wp-json/wp/v2/media/99")
end

function test_fetch_events_url()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:fetch_events(50, 25)
  -- Sorted: limit, since_seq
  sn.test.eq(last_get_url, "http://wp.test/wp-json/sn-wp/v1/events?limit=25&since_seq=50")
end

function test_fetch_categories_url()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  client:fetch_categories({ page = 1, per_page = 50 })
  sn.test.eq(last_get_url, "http://wp.test/wp-json/wp/v2/categories?page=1&per_page=50")
end

-- Pagination headers

function test_pagination_headers_extracted()
  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  local res = client:fetch_posts()
  sn.test.eq(res.ok, true)
  sn.test.eq(res.total, 42)
  sn.test.eq(res.total_pages, 5)
end

-- Error handling

function test_non_200_returns_error()
  mock_response = { status = 403, body = "Forbidden", headers = {} }

  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  local res = client:status()
  sn.test.eq(res.ok, false)
  sn.test.eq(res.err, "HTTP 403")
  sn.test.eq(res.status, 403)
end

function test_json_decode_failure_returns_error()
  mock_response = { status = 200, body = "null", headers = {} }

  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  local res = client:status()
  sn.test.eq(res.ok, false)
  sn.test.eq(res.err, "JSON decode failed")
end

-- Preview fetch logic

function test_fetch_preview_uses_autosave_when_available()
  local call_count = 0
  sn.http.get = function(url, opts)
    call_count = call_count + 1
    last_get_url = url
    last_get_opts = opts
    -- First call is autosaves - return one result
    if call_count == 1 then
      return { status = 200, body = "has_autosave", headers = {} }
    end
    return mock_response
  end
  sn.json.dec = function(s)
    if s == "has_autosave" then
      return { { id = 100, title = "Draft v2" } }
    end
    return {}
  end

  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  local res = client:fetch_preview(42)

  sn.test.eq(res.ok, true)
  sn.test.eq(res.source, "autosave")
  sn.test.eq(res.data.id, 100)
  sn.test.eq(call_count, 1)
end

function test_fetch_preview_falls_back_to_draft()
  local call_count = 0
  sn.http.get = function(url, opts)
    call_count = call_count + 1
    last_get_url = url
    last_get_opts = opts
    return { status = 200, body = "call_" .. call_count, headers = {} }
  end
  sn.json.dec = function(s)
    if s == "call_1" then return {} end         -- empty autosaves
    if s == "call_2" then return { id = 42, status = "draft" } end
    return nil
  end

  local client = sn.md.wp_client.new({ base_url = "http://wp.test" })
  local res = client:fetch_preview(42)

  sn.test.eq(res.ok, true)
  sn.test.eq(res.source, "draft")
  sn.test.eq(res.data.id, 42)
  sn.test.eq(call_count, 2)
end
