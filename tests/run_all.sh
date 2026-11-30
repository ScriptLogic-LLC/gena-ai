#!/usr/bin/env bash
# tests/run_all.sh — contract suite entrypoint: every module, same gate.
# Honors the pinned toolchain (terraform 1.11.4 per CI defaults) and leaves no
# credentials requirement: init runs -backend=false, validate is schema-only.
# Exit nonzero on the first failing module (fail fast); rerun per-module during dev:
#   bash tests/module/aws-scp-deny-baseline.sh
set -euo pipefail
shopt -s nullglob
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Shared provider cache: without it every module's `terraform init` downloads its own
# ~650 MB provider copy (34 modules once filled a developer disk).
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-$HOME/.terraform.d/plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"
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
# Counts come from the filesystem, never from prose: these are the numbers the
# docs must agree with (enforced by tests/docs_counts.sh --check).
eval "$(bash "$ROOT/tests/docs_counts.sh" --shell)"
echo "inventory: ${MODULES} modules · ${LEAFS} leafs · ${TFTEST_FILES} terraform-test files (${TFTEST_RUNS} runs)"
echo "=== contract suite: ${PASS} passed, ${FAIL} failed ==="
if [[ "$FAIL" -gt 0 ]]; then printf 'failed: %s\n' "${FAILED[*]}" >&2; exit 1; fi
