-- Tests for publish_media.lua

local mod

function before_each()
  -- Mock sn globals
  sn.crypto = {
    hmac_sha256 = function(key, data)
      -- Deterministic mock: return a fixed hash based on input length
      return "hash_" .. tostring(#data) .. "_" .. key
    end,
  }
  sn.st = {
    put = function() return {created = true, existed = false} end,
    resolve = function(_, key) return "https://cdn.example.com/" .. key end,
    head = function() return nil end,
  }
  sn.http = {
    get = function()
      return {status = 200, body = "fake-image-bytes"}
    end,
  }
  ctx = ctx or {}
  ctx.secret = function() return "" end
  ctx.log = function() end

  mod = require("fl/publish_media")
end

-- ---------------------------------------------------------------------------
-- file_extension
-- ---------------------------------------------------------------------------

function test_file_extension_from_mime_jpeg()
  local ext = mod._file_extension("image/jpeg", nil)
  sn.test.eq(ext, "jpg")
end

function test_file_extension_from_mime_png()
  local ext = mod._file_extension("image/png", nil)
  sn.test.eq(ext, "png")
end

function test_file_extension_from_mime_webp()
  local ext = mod._file_extension("image/webp", nil)
  sn.test.eq(ext, "webp")
end

function test_file_extension_from_mime_pdf()
  local ext = mod._file_extension("application/pdf", nil)
  sn.test.eq(ext, "pdf")
end

function test_file_extension_from_mime_mp4()
  local ext = mod._file_extension("video/mp4", nil)
  sn.test.eq(ext, "mp4")
end

function test_file_extension_fallback_to_url()
  local ext = mod._file_extension("application/octet-stream", "https://wp.example.com/uploads/photo.TIFF")
  sn.test.eq(ext, "tiff")
end

function test_file_extension_url_no_mime()
  local ext = mod._file_extension(nil, "https://wp.example.com/uploads/doc.docx")
  sn.test.eq(ext, "docx")
end

function test_file_extension_default_bin()
  local ext = mod._file_extension(nil, nil)
  sn.test.eq(ext, "bin")
end

function test_file_extension_unknown_mime_no_url_ext()
  local ext = mod._file_extension("application/x-custom", "https://example.com/blob")
  sn.test.eq(ext, "bin")
end

-- ---------------------------------------------------------------------------
-- build_object_key
-- ---------------------------------------------------------------------------

function test_build_object_key_format()
  local key = mod._build_object_key("site42", 123, "abc123def", "jpg")
  sn.test.eq(key, "wp/site42/media/123/abc123def.jpg")
end

function test_build_object_key_default_site()
  local key = mod._build_object_key("default", 1, "h", "png")
  sn.test.eq(key, "wp/default/media/1/h.png")
end

-- ---------------------------------------------------------------------------
-- content_hash determinism
-- ---------------------------------------------------------------------------

function test_content_hash_deterministic()
  local h1 = mod._content_hash("hello world")
  local h2 = mod._content_hash("hello world")
  sn.test.eq(h1, h2)
end

function test_content_hash_different_input()
  local h1 = mod._content_hash("hello")
  local h2 = mod._content_hash("world")
  sn.test.neq(h1, h2)
end

function test_content_hash_calls_hmac()
  -- Verify it uses the fixed HMAC key
  local called_key = nil
  sn.crypto.hmac_sha256 = function(key, data)
    called_key = key
    return "mock_hash"
  end
  local h = mod._content_hash("test data")
  sn.test.eq(called_key, "sn-wp-media-hash")
  sn.test.eq(h, "mock_hash")
end
