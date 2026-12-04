#!/usr/bin/env bash
# scripts/check.sh: run lint, then the offline tests.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
"$root/scripts/lint.sh"
"$root/scripts/test.sh"
