function test_rag_citations_render_formats_lines()
  local rendered = sn.md.rag_citations.render({
    { title = "Deploy Runbook", citation = "docs/runbook.md#L10", metadata = { modality = "image" } },
    { source_ref = "docs/postmortem.md", citation = "docs/postmortem.md#L4" },
  }, { heading = "Sources" })

  sn.test.contains(rendered, "Sources")
  sn.test.contains(rendered, "1. Deploy Runbook (image) [docs/runbook.md#L10]")
  sn.test.contains(rendered, "2. docs/postmortem.md [docs/postmortem.md#L4]")
end
