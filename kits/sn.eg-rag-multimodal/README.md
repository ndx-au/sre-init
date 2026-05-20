# sn.eg-rag-multimodal

Example multimodal retrieval app for Sentinel's RAG runtime.

It exposes a compact operator page backed by:

- `sn.core-rag` query helpers
- `sn.rag.search` with modality filters
- deterministic citation rendering for mixed text, image, audio, video, and PDF results
- a kit form and response template for fast multimodal UAT

Routes:

- `/kt/sn/eg-rag-multimodal/`
- `/kt/sn/eg-rag-multimodal/fm/query`

## Included Components

- `fl/query_submit.lua`: form-driven multimodal retrieval flow.
- `tp/home.html`: operator-facing lookup page with modality presets.
- `tp/query-result.html`: result page with retrieval summary, modality badges, and citations.

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | `sn.core-rag` installed | Declared as kit dependency |
| `sn.rag.search` | Required | Uses modality filters and source-prefix scoping |
| Multimodal corpus | Recommended | Best demonstrated with image/audio/video/PDF watch-folder content |

## Test Coverage

- `fl/query_submit_test.lua`
