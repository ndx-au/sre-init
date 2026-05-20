function before_each()
  sn.rag = {
    upsert = function(params)
      return {
        document_id = params.document_id or "ingested-1",
        chunk_count = 3,
        source_ref = params.source_ref,
      }
    end
  }
end

function test_ingest_webhook_uses_connector()
  local result, err = main({
    payload = {
      name = "Deploy Notes",
      path = "docs/deploy-notes.md",
      text = "rollout checklist",
    }
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.accepted, true)
  sn.test.eq(result.result.chunk_count, 3)
  sn.test.eq(result.result.source_ref, "docs/deploy-notes.md")
end
