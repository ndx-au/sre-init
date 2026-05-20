# rag_ingest Connector Skill

## Purpose
Validate document payloads before handing them to `sn.rag.upsert`.

## Function

- `sn.cn.rag_ingest.call(params)`

## Required Fields

- `title`
- `source_ref`
- `content`

## Optional Fields

- `document_id`
- `tags`
- `metadata`
