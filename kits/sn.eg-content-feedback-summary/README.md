# sn.eg-content-feedback-summary

Wave 1 content example kit derived from n8n-style form feedback summarization workflows.

## What It Demonstrates

- public feedback form intake
- kit-scoped SQLite storage for submissions
- deterministic theme extraction and rolling summary generation
- JSON status endpoint for challenger-driven regression

## Source Pattern

- `MK-10 Summarize Form Feedback via GPT-4`

## Routes

- `/kt/sn/eg-content-feedback-summary/`
- `/wh/content-feedback/status`

## Included Components

- `md/feedback.lua`: theme scoring, submission persistence, and rolling summary generation.
- `fl/feedback_submit.lua`: form-driven feedback intake flow.
- `fl/status.lua`: summary/status webhook flow for dashboards and challengers.

## Skill Twins

- `md/feedback.lua.md`
- `fl/feedback_submit.lua.md`
- `fl/status.lua.md`

## Compatibility Matrix

| Surface | Requirement | Notes |
| --- | --- | --- |
| Sentinel runtime | Kit SQLite enabled | Keeps feedback history local to the example kit |
| `sn.db` | Required | Used for entry storage and summary rollups |

## Test Coverage

- `md/feedback_test.lua`
- `fl/feedback_submit_test.lua`
- `fl/status_test.lua`
