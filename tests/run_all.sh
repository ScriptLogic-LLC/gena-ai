#!/usr/bin/env bash
# tests/run_all.sh — contract suite entrypoint: every module, same gate.
# Honors the pinned toolchain (terraform 1.11.4 per CI defaults) and leaves no
# credentials requirement: init runs -backend=false, validate is schema-only.
# Exit nonzero on the first failing module (fail fast); rerun per-module during dev:
#   bash tests/module/aws-scp-deny-baseline.sh
set -euo pipefail
shopt -s nullglob
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0; FAIL=0; FAILED=()
# Tests are per-module: tests/module/<cloud>-<name>.sh wraps tests/lib/run_module.sh.
for t in "$ROOT"/tests/module/*.sh; do
  [[ -e "$t" ]] || { echo "no module wrappers in tests/module/ (*.sh)" >&2; exit 1; }
  name="$(basename "$t" .sh)"
  if bash "$t"; then
    PASS=$((PASS + 1))
  else
    FAIL=$((FAIL + 1)); FAILED+=("$name")
  fi
done
echo "=== contract suite: ${PASS} passed, ${FAIL} failed ==="
if [[ "$FAIL" -gt 0 ]]; then printf 'failed: %s\n' "${FAILED[*]}" >&2; exit 1; fi
