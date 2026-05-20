function before_each()
  sn.rag = {
    search = function(params)
      sn.test.eq(params.modalities[1], "image")
      return {
        query = params.query,
        results = {
          {
            title = "Deploy Runbook",
            source_ref = "docs/runbook.md",
            citation = "docs/runbook.md#L10",
            metadata = {
              modality = "image",
            },
          }
        },
        summary = {
          result_count = 1,
        }
      }
    end
  }
end

function test_rag_search_query_renders_citations()
  local result, err = sn.md.rag_search.query({
    query = "blue green deployment",
    tags = { "deploy" },
    modalities = { "image" },
  })

  sn.test.eq(err, nil)
  sn.test.eq(result.query, "blue green deployment")
  sn.test.contains(result.citation_text, "Deploy Runbook")
  sn.test.contains(result.citation_text, "(image)")
end

function test_rag_search_requires_query()
  local result, err = sn.md.rag_search.query({})

  sn.test.eq(result, nil)
  sn.test.eq(err, "query is required")
end
