# persona_templates Skill

## Purpose
Build deterministic system prompts from a compact persona definition instead of scattering string concatenation across flows.

## Function

- `sn.md.persona_templates.compose(params)`

## Supported Fields

- `name`
- `mission`
- `tone`
- `goals`
- `guardrails`

## Output

A single system prompt string suitable for `sn.ai.chat` or session initialization.
