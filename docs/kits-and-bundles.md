# Kits and bundles

Starter kits in this repository are templates you install into an SRE. They are not embedded in the harness binary — the harness copies them from sre-init (git, SKM, or `--with-local`).

---

## Installing bundles

WordPress bundles remain unqualified pending validation and recovery trials.

From [manifest.yaml](../manifest.yaml):

| Bundle | Kits |
|--------|------|
| **core** | sn.core-agent, sn.core-rag, sn.telemetry, sn.tools-http, sn.supervisor |
| **examples** | sn.eg-support, sn.eg-itops, sn.eg-rag-chat, sn.example-support, sn.example-itops |
| **wp-central** | sn.wp-central, sn.wp-preview |
| **wp-edge** | sn.wp-edge |

```bash
sentinel sre init --with-bundle core
sentinel sre bundle install core
sentinel sre bundle install core,examples
```

Requires harness version `>= requires_harness` in the manifest (currently `>=0.3.0`).

---

## What each core kit provides

| Kit | Purpose |
|-----|---------|
| **sn.core-agent** | Agent entrypoints: persona templates, memory wrappers, webhook receiver |
| **sn.core-rag** | RAG search and citation helpers over harness RAG store |
| **sn.telemetry** | Expiration notification stub only. No email is sent. |
| **sn.tools-http** | HTTP connector patterns for external APIs |
| **sn.supervisor** | Supervision and health coordination flows |

Read each kit's `README.md` for compatibility matrix and required secrets.

---

## Example kits (examples bundle)

| Kit | Demonstrates |
|-----|----------------|
| sn.eg-support | Support ticket style workflows |
| sn.eg-itops | IT operations automation |
| sn.eg-rag-chat | RAG-backed chat UI |
| sn.example-support / sn.example-itops | Legacy compatibility examples |

---

## Kits in repo, not in a bundle

These kits exist under `kits/`, but they are deliberately omitted from the bundles defined in [`manifest.yaml`](../manifest.yaml) (see the `unbundled_kits:` list there).

This list in `manifest.yaml` is the source of truth for intentionally unbundled kits (helps with documentation and automated congruence checks).

Install by copying the directory into your SRE root:

| Kit | Focus |
|-----|--------|
| sn.eg-business-invoice-tracker | Invoice tracking |
| sn.eg-content-feedback-summary | Feedback summaries |
| sn.eg-ops-health-monitor | URL health monitoring |
| sn.eg-rag-multimodal | Multimodal RAG query UI |
| sn.eg-sales-lead-capture | Lead capture forms |

---

## Creating your own kit

```bash
sentinel sre kit new acme.billing --desc "Payment workflows" -p .
```

Or create `{namespace}.{name}/kit.yaml` manually at the SRE root:

```yaml
name: Billing
version: 1.0.0
description: Payment and invoice flows
author: Your Team
```

Add `fl/`, `cn/`, `md/` as needed. **Do not list flows in kit.yaml.**

### Kit quality checklist

- [ ] `README.md` with **Compatibility Matrix** table
- [ ] Skill twin (`.md`) for every Lua/YAML code file you maintain
- [ ] `_test.lua` for Lua modules and flows you ship
- [ ] `sentinel sre validate` passes

---

## Kit enable/disable at runtime

```bash
curl -X POST http://localhost:8080/hl/kt/sn/core-agent/off
curl -X POST http://localhost:8080/hl/kt/sn/core-agent/on
curl -X POST http://localhost:8080/hl/kt/sn/core-agent/rl
```

List kits: `GET /hl/kt`.

---

## Marketplace kits

When SKM is configured, install licensed kits:

```bash
sentinel login
sentinel sre kit install acme.billing@1.2.0
```

See [Licensing and marketplace](licensing.md).
