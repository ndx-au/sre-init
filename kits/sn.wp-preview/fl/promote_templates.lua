-- promote_templates.lua — Copy renderable assets from wp-preview to dispatch folder.
--
-- Promotes Go templates, page definitions, and static assets from the
-- sn.wp-preview kit to the dispatch folder at _data/wp-edge-kit/.
-- Edge nodes sync from this folder via rsync/SSH.
--
-- This is a convenience flow. The same operation can be done manually:
--   cp -R sn.wp-preview/tp/. _data/wp-edge-kit/tp/
--   cp -R sn.wp-preview/pb/. _data/wp-edge-kit/pb/
--   cp -R sn.wp-preview/pg/. _data/wp-edge-kit/pg/

function setup() end

function main(params)
  -- This flow requires a runtime helper for file operations.
  -- For now, log the intent and return instructions.
  -- A future runtime addition (sn.fs.copy or sn.exec) will automate this.

  ctx.log("info", "template promotion requested")

  local dirs = {"tp", "pb", "pg"}
  local source_kit = "sn.wp-preview"
  local dispatch = "_data/wp-edge-kit"

  return {
    ok = true,
    action = "promote_templates",
    source = source_kit,
    destination = dispatch,
    dirs = dirs,
    instructions = "Run manually: for d in tp pb pg; do mkdir -p " .. dispatch .. "/$d && cp -R " .. source_kit .. "/$d/. " .. dispatch .. "/$d/ || exit 1; done",
    note = "Automated file copy will be available when sn.fs API is added to the runtime.",
  }
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_promote_templates = main end
