#!/usr/bin/env bash
# tests/lib/common.sh — shared helpers for the module contract suite.
# Sourced by every tests/module/*/*.sh. No test logic here, only plumbing.
# Convention: a PASS line per check, FAIL line + nonzero exit on violation.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MODULES_DIR="${REPO_ROOT}/infra/modules"

pass() { printf '  PASS: %s\n' "$*"; }
fail() { printf '  FAIL: %s\n' "$*" >&2; return 1; }
info() { printf '  INFO: %s\n' "$*"; }

# usage: module_dir <cloud> <name>  -> prints absolute path, fails if absent
module_dir() {
  local d="${MODULES_DIR}/$1/$2"
  [[ -d "$d" ]] || { fail "module dir missing: $1/$2"; return 1; }
  printf '%s' "$d"
}

require_file() { [[ -f "$1" ]] || { fail "missing file: $1"; return 1; }; }
