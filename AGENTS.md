# AGENTS.md

Notes for working on this code. User documentation is in `README.md`.

- `bin/tool-xdg-install` is the only entry point; it sources `lib/*.sh` and one `tools/<name>/main.sh`.
- Direction: `bin` uses `lib` and `tools`; `tools` use only `lib`; tools never use each other.
- Scope: download, verify sha256, place, link. No dependency resolution, package index, plugins or self-update.
- Write only to the XDG data, state and cache directories and the bin dir; never replace a file or link the project did not create.
- Executables (`bin/`, `scripts/`) use `set -euo pipefail`; `lib/` and `tools/` are sourced and set no options.
- Report errors with `die`; write temporary files next to the target and rename them into place.
- Comments: a header line with path and purpose, `# name <args>: what it does` above functions, `# --- section ---` in longer files.
- Code must be shellcheck clean and shfmt formatted (tabs).
- Tests are bats in `tests/`: offline, temporary `HOME`, fake release generated per test.
- Maintenance and CI scripts live in `scripts/`. Only `scripts/upstream.sh` and `scripts/live.sh` use the network.
- `mise` tasks only call `scripts/`; `mise run check` must pass.
