if not sn then
  error("sn global not found - module must be loaded after harness setup")
end

sn.md = sn.md or {}
sn.md.tool_bundle = {}

function sn.md.tool_bundle.http_json_tool(opts)
  opts = opts or {}

  return {
    name = opts.name or "http_json_request",
    description = opts.description or "Executes an HTTP request with JSON defaults.",
    parameters = {
      type = "object",
      properties = {
        url = { type = "string" },
        method = { type = "string" },
        body = { type = "string" },
      },
      required = { "url" }
    },
    target = function(args)
      return sn.cn.http_json.call({
        url = args.url,
        method = args.method,
        body = args.body,
      })
    end
  }
end
