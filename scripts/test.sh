#!/usr/bin/env bash
# scripts/test.sh: run the offline bats tests against a generated fake release.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
bats tests
