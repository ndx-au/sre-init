# sn.core-rag

Base RAG kit for projects that need safe document ingestion, multimodal-aware query helpers, and operator-visible citations.

## Included Components

- `cn/rag_ingest.lua`: validates and forwards document upserts to `sn.rag.upsert`.
- `md/rag_search.lua`: consistent query wrapper with optional citation rendering and modality filters.
- `md/rag_citations.lua`: deterministic citation formatting for responses and audits, including modality labels.
- `fl/ingest_webhook.lua`: lightweight flow for webhook-driven ingestion entrypoints.

## Skill Twins

- `cn/rag_ingest.lua.md`
- `md/rag_search.lua.md`
- `md/rag_citations.lua.md`
- `fl/ingest_webhook.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Current RAG baseline | Uses target-state `sn.rag` API |
| `sn.rag.upsert` | Required for ingestion | Connector returns explicit error if unavailable |
| `sn.rag.search` | Required for retrieval | Wrapper preserves filters, modality selections, and limit defaults |

## Test Coverage

- `cn/rag_ingest_test.lua`
- `md/rag_search_test.lua`
- `md/rag_citations_test.lua`
- `fl/ingest_webhook_test.lua`
