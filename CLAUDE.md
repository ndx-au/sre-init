# Sentinel SRE

**Agent orientation lives in [AGENTS.md](AGENTS.md)** — read that file first for harness API control, vault, storage, backups, and layout.

This file exists for Claude Code discovery. Content is intentionally short to avoid duplicating `AGENTS.md`.

```bash
sentinel harness start -p <path/to/sre>
sentinel dashboard start --sre-location <path/to/sre>
sentinel sre validate -p <path/to/sre>
```

See also: [sre-init docs](https://github.com/ndx-video/sre-init/tree/main/docs) and skills under `.claude/skills/` or `.cursor/skills/` after `sentinel sre init --with-bundle`.
