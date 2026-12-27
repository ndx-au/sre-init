# sn.fcms-site

M7-native Sentinel File CMS starter kit demonstrating:

- **Content (`ct/`)**: Markdown pages (`index.md`, `about.md`) with YAML frontmatter.
- **Pages (`pg/`)**: Route configuration (`home.yaml`).
- **Templates (`tp/`)**: Go `html/template` layout (`page.gohtml`).
- **Static assets (`pb/`)**: Stylesheet (`styles.css`).
- **Forms (`fm/`) & M7 Handler (`fl/`)**: Contact intake form (`fm/contact.yaml`) handled by `fl/contact_submit.lua` via the `kf.sn.fcms-site.contact` sidecar event trigger, persisting submissions in SQLite.
- **Pure Lua helpers (`lib/content.lua`)**: Submission normalization and validation with `*.lua.md` skill twins.
- **Isolated tests (`test/`)**: Declarative `flowtest` YAML fixture (`test/contact_submit.yaml`) and Lua unit tests (`test/content_test.lua`).

## Running Tests

From an SRE root containing `sn.fcms-site`:

```bash
sentinel sre validate -p .
sentinel sre test -p .
```
