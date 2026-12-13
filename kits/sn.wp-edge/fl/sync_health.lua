-- sync_health.lua — Report edge replica health and sync status.
--
-- Returns sync checkpoint data, content counts, and last-success timestamps
-- for operator visibility. Does not modify state.

local function ensure_modules()
  if not sn or not sn.md or not sn.md.wp_repo then
    require("md/repository")
  end
end

function setup() end

function main(params)
  ensure_modules()
  sn.md.wp_repo.bootstrap()

  local last_sync = sn.md.wp_repo.get_checkpoint("full_sync_last_success") or "never"
  local last_reconcile = sn.md.wp_repo.get_checkpoint("reconcile_last_run") or "never"
  local last_ack_seq = tonumber(sn.md.wp_repo.get_checkpoint("last_ack_seq") or "0")

  local failed_seq = tonumber(sn.md.wp_repo.get_checkpoint("reconcile_failed_seq") or "0")
  local post_count = sn.md.wp_repo.content_count("post", "publish")
  local page_count = sn.md.wp_repo.content_count("page", "publish")
  local draft_count = sn.md.wp_repo.content_count("post", "draft") + sn.md.wp_repo.content_count("page", "draft")
  local deleted_count = sn.md.wp_repo.content_count("post", "deleted") + sn.md.wp_repo.content_count("page", "deleted")

  return {
    ok = true,
    sync = {
      last_full_sync = last_sync,
      last_reconcile = last_reconcile,
      last_reconcile_success = sn.md.wp_repo.get_checkpoint("reconcile_last_success") or "never",
      failed_seq = failed_seq,
      retries = tonumber(sn.md.wp_repo.get_checkpoint("reconcile_retries") or "0"),
      last_ack_seq = last_ack_seq,
    },
    content = {
      posts = post_count,
      pages = page_count,
      drafts = draft_count,
      deleted = deleted_count,
    },
    healthy = last_sync ~= "never" and failed_seq == 0,
  }
end

function cleanup() end

function failed(err)
  error(err)
end

-- Test discovery loads every sibling flow into the same Lua state.
if sn.test then wp_sync_health = main end
