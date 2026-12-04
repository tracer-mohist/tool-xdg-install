#!/usr/bin/env bash
# scripts/fmt.sh: format all bash files with shfmt.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

files=(bin/tool-xdg-install lib/*.sh tools/*/main.sh tests/helper.bash scripts/*.sh)
shfmt -w "${files[@]}"
