function before_each()
  sn.md = sn.md or {}
  sn.md.rag_search = {
    query = function(params)
      sn.test.eq(params.query, "show me the release gate screenshot")
      sn.test.eq(params.modalities[1], "image")
      sn.test.eq(params.source_prefixes[1], "watch:wf-1/")
      return {
        citation_text = "Retrieved Sources\n1. Release Gate Screenshot (image) [watch:wf-1/release-gate.png]",
        summary = {
          method = "hybrid_rrf",
          result_count = 1,
        },
        results = {
          {
            title = "Release Gate Screenshot",
            source_ref = "watch:wf-1/release-gate.png",
            citation = "watch:wf-1/release-gate.png",
            content = "[image] release-gate.png",
            score = 0.98,
            metadata = {
              modality = "image",
            },
          }
        }
      }, nil
    end
  }
end

function test_query_submit_passes_modalities_and_formats_results()
  local result = run({
    form = {
      query = "show me the release gate screenshot",
      modalities = "image",
      source_prefixes = "watch:wf-1/",
      limit = "4",
    }
  })

  sn.test.eq(result.ok, true)
  sn.test.eq(result.result_count, 1)
  sn.test.eq(result.results[1].modality, "image")
  sn.test.eq(result.modality_counts.image, 1)
  sn.test.contains(result.citation_text, "Release Gate Screenshot")
end

function test_query_submit_returns_error_payload_when_search_fails()
  sn.md.rag_search.query = function()
    return nil, "rag unavailable"
  end

  local result = run({
    form = {
      query = "show me the release gate screenshot",
    }
  })

  sn.test.eq(result.ok, false)
  sn.test.eq(result.error, "rag unavailable")
  sn.test.eq(result.result_count, 0)
end
