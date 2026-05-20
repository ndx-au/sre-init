function before_each()
  sn.rag = {
    upsert = function(params)
      return {
        document_id = params.document_id or "generated-id",
        chunk_count = 2,
        source_ref = params.source_ref,
        metadata = params.metadata,
      }
    end
  }
end

function test_rag_ingest_passes_tags_into_metadata()
  local result, err = sn.cn.rag_ingest.call({
    title = "Deploy Notes",
    source_ref = "kb/deploy-notes.md",
    content = "blue green deployment notes",
    tags = { "deploy", "ops" },
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.chunk_count, 2)
  sn.test.eq(result.metadata.tags[1], "deploy")
end

function test_rag_ingest_requires_title()
  local result, err = sn.cn.rag_ingest.call({
    source_ref = "kb/deploy-notes.md",
    content = "blue green deployment notes",
  })

  sn.test.eq(result, nil)
  sn.test.eq(err, "title is required")
end
