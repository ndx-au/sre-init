# Licensing and marketplace

Sentinel can integrate with the **Sentinel Kit Marketplace (SKM)** to install signed kits, manage licenses, and receive updates. Starter bundles from [sre-init](https://github.com/ndx-au/sre-init) install without SKM when using `--with-local PATH --with-bundle core`.

---

## When you need SKM

| Scenario | SKM required? |
|----------|----------------|
| `sentinel sre init --with-bundle core` from sre-init git/local | No |
| `sentinel sre kit install acme.billing` | Yes |
| `sentinel sre bundle install` (remote resolution) | Yes (fallback to local sre-init if unreachable) |
| Phone-home license verification | Yes (for licensed tiers) |

---

## License keys

Signed tokens with tier prefix:

```
sk_free_<payload>.<signature>
sk_ent_<payload>.<signature>
```

| Tier | Typical limits |
|------|----------------|
| **free** | 1 harness instance, free marketplace kits |
| **enterprise** | Configurable instances, premium kits/features, optional expiry |

Activate via dashboard or CLI after `sentinel login`.

---

## Authentication (CLI)

SKM uses **device code flow** (RFC 8628) for interactive login:

```bash
sentinel login
```

Long-running automation uses **Personal Access Tokens** stored in `.sentinel/config.json` under marketplace settings.

---

## Installing marketplace kits

```bash
sentinel login
sentinel sre kit install acme.billing
sentinel sre kit install acme.billing@1.2.0
sentinel sre kit update acme.billing
```

Downloads are **Ed25519-signed**; the harness verifies signature and checksum before extraction.

---

## Phone-home verification

Licensed deployments periodically verify with SKM:

- Confirms license still active
- Updates instance lease count
- Returns signed receipt for grace/offline policy

If SKM is unreachable, harness behavior follows grace rules configured for your license tier — monitor dashboard marketplace status.

---

## Bundles via SKM

```bash
sentinel sre bundle list
sentinel sre bundle install core@1.0.0
sentinel sre bundle status
```

Bundle definitions mirror [manifest.yaml](../manifest.yaml) in sre-init; SKM may pin exact kit versions.

---

## Resilience

The marketplace client uses circuit breakers and backoff for transient failures. Air-gapped sites should use:

```bash
sentinel sre init --with-local /path/to/sre-init --with-bundle core
```

---

## Security practices

- Do not commit license keys or PATs to git
- Rotate API tokens if leaked
- Treat kit signatures as mandatory — do not bypass verification

For installation issues, see [Troubleshooting](troubleshooting.md).
