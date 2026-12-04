#!/usr/bin/env bash
# scripts/lint.sh: run shellcheck and shfmt -d over all bash files.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

files=(bin/tool-xdg-install lib/*.sh tools/*/main.sh tests/helper.bash scripts/*.sh)
shellcheck "${files[@]}"
shfmt -d "${files[@]}"
