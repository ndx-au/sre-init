---
name: sre-n8n-converter
description: >
  Convert n8n workflow export JSON files into idiomatic Sentinel kits. Use this skill when
  analyzing n8n workflows, mapping n8n triggers and nodes to Sentinel flows/connectors/modules,
  extracting credentials into the vault, refactoring visual node graphs into procedural Lua,
  generating kit scaffolds and skill twins, and creating example kits such as sn.eg-* from
  n8n automations. Covers trigger mapping, connector/module extraction, data/state migration,
  events.yaml wiring, webhook/manual/cron/event translation, testing, and conversion pitfalls.
paths:
  - "**/*n8n*.json"
  - "**/n8n*"
  - "kits/sn.eg-*/**"
  - "**/*.json"
---


# n8n to Sentinel Kit Conversion

Convert the workflow's behavior, not its node graph.

## Outcomes

For each converted workflow, produce:

- a kit directory `{ns}.{name}/`
- `kit.yaml`
- only the folders actually needed: `fl/`, `cn/`, `md/`, `fm/`, `tp/`, `pb/`
- skill twins for every generated Lua file
- an explicit secret inventory for vault setup
- a short UAT checklist

Default namespace for examples: `sn.eg-*`

## Conversion Rules

1. Refactor, do not transliterate.
   The target is clean Sentinel code, not a one-to-one replay of n8n nodes and edges.

2. Prefer one coherent flow over many tiny node-shaped helpers.
   Keep orchestration in `fl/*.lua`. Extract only reusable or integration-heavy logic.

3. Put external service logic in connectors.
   Reusable API calls belong in `cn/`. Small data shaping stays inline unless it becomes noisy.

4. Keep pure logic in modules.
   Use `md/` for transforms, normalization, templating helpers, ranking logic, and shared parsing.

5. Move every credential into the vault.
   Never hardcode secrets. Use `ctx.secret("name")` in runtime code and document required secret names.

6. Preserve semantics, not topology.
   Parallel branches, retries, conditions, and fan-out should be re-expressed in straightforward Lua.

7. Prefer explicit failure handling.
   n8n often hides failure behavior in UI defaults. Sentinel code must make it obvious.

## Workflow

### 1. Read the n8n export first

Identify:

- workflow purpose
- entrypoints: webhook, schedule, manual trigger, app event
- external services and credentials
- data stores
- code nodes and transformations
- branching, retry, wait, and loop behavior
- outputs the user/operator actually cares about

Summarize the workflow in a few sentences before writing code.

### 2. Choose the Sentinel shape

Map the workflow into one of these patterns:

- single trigger flow
- trigger flow plus connectors
- form-driven kit UI plus event-wired flow
- webhook flow plus modules for transformation
- multi-flow kit only if the original workflow is truly multiple concerns

Do not split into multiple flows just because n8n had many nodes.

### 3. Scaffold the kit

Create:

- `kit.yaml`
- minimal directory set
- initial flow file
- `events.yaml` only if forms are involved

Use Sentinel naming:

- kit dir: `{ns}.{name}`
- flow ID: `{ns}-{name}:{flow}`
- prefer hyphens, not underscores

### 4. Translate triggers correctly

#### n8n trigger mapping

- Webhook node -> lifecycle flow with `triggers = { webhook("/path") }`
- Schedule/Cron node -> lifecycle flow with `triggers = { cron("...") }`
- Event-style source -> lifecycle flow with `triggers = { event("pattern") }`
- Manual/test-only trigger -> plain lifecycle flow callable through `/fl/{id}/run`
- Form submission UX -> form in `fm/` plus `events.yaml` wiring to a flow

Important:

- Standard triggered flows use lifecycle hooks: `setup`, `main`, `cleanup`, `failed`
- Form submission flows may use the trigger-return pattern if that is the cleanest fit
- Do not force form behavior into webhook flows

### 5. Extract connectors and modules

Use a connector when the logic:

- calls an external API
- handles auth headers/signing
- will likely be reused by more than one flow
- benefits from a stable service-specific interface

Use a module when the logic:

- is pure computation
- formats payloads
- normalizes input/output
- ranks, filters, validates, or maps data

Keep in the flow when the logic is:

- short
- specific to that one orchestration
- easier to read inline than behind another abstraction

### 6. Translate node types idiomatically

#### Common mappings

- HTTP Request -> `sn.http.*` or a connector
- Code node -> inline Lua or `md/*.lua`
- Set/Edit Fields -> Lua table construction
- IF/Switch -> `if/elseif/else`
- Merge -> explicit Lua table/list merge
- Wait/Delay -> `sn.sleep(...)` only when truly required
- Database node -> `sn.db.query`, `sn.db.exec`, `sn.db.transaction`
- Webhook response shaping -> return structured table from `main(params)`
- Error branch -> `failed()` or explicit guarded call path

Do not emulate n8n's item-array semantics unless the workflow genuinely depends on per-item streaming behavior.

### 7. Convert state and storage

Map workflow state intentionally:

- transient payloads -> Lua locals/tables
- durable workflow state -> kit SQLite via `sn.db.*`
- secrets -> vault only
- files/blobs -> Sentinel upload/storage path if needed, not ad hoc local files

If the n8n workflow used mutable execution state across branches, redesign it as:

- one transaction
- one state table
- or one clear aggregation step

### 8. Handle credentials explicitly

For every n8n credential reference:

- identify the provider/service
- choose a secret name
- wire code to `ctx.secret("...")`
- document where the secret is used

Preferred naming style:

- `slack.bot_token`
- `jira.api_token`
- `openai.api_key`
- `deepseek.api_key`

If one workflow uses several credentials, list them in the skill twins and kit notes.

### 9. Error handling

Guard external boundaries:

- `sn.http.*`
- `sn.json.dec`
- `sn.db.*`
- connector calls

Use `pcall()` where failure is expected or recoverable. Do not wrap every line blindly.

On failure:

- log with `ctx.log("error", ...)`
- return a useful structured error when the caller needs it
- use `failed()` for lifecycle cleanup/alerts

### 10. Produce skill twins

Generate a `.md` twin for each Lua file in:

- `fl/`
- `cn/`
- `md/`

Each twin should briefly cover:

- purpose
- triggers or call surface
- secrets used
- database tables touched
- expected inputs/outputs
- failure behavior

## Sentinel-Specific Guardrails

- All flows are kit-scoped.
- Use documented flow IDs, not ad hoc aliases.
- Prefer one kit per converted workflow family.
- Keep example kits realistic and runnable.
- Do not leave placeholder connectors or fake stubs when the real behavior is obvious and implementable.
- Do not put secret values in repo files, tests, docs, or fixture JSON.
- If a workflow is mostly CMS/UI behavior, consider forms/pages/templates instead of forcing everything into a backend-only flow.

## Output Checklist

Before finishing a conversion, verify:

- kit names follow Sentinel conventions
- triggers are mapped correctly
- credentials are vault-referenced
- external API logic is centralized sensibly
- unnecessary node-shaped abstractions were removed
- flow code is readable as a normal Lua program
- skill twins exist
- basic tests or probe steps exist
- the converted kit is runnable in an SRE without hidden manual fixes

## Preferred Response Shape

When using this skill, report conversions in this order:

1. n8n workflow summary
2. chosen Sentinel kit structure
3. trigger mapping
4. secret inventory
5. files created/changed
6. verification steps

