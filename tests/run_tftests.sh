#!/usr/bin/env bash
# tests/run_tftests.sh — run every module's native `terraform test` fixtures.
#   bash tests/run_tftests.sh                 # all modules that ship tests/*.tftest.hcl
#   bash tests/run_tftests.sh aws/rds-guardrails gcp/alert-policies   # a subset
# Uses a shared plugin cache so 34 modules don't each download ~650 MB of providers
# (that filled a developer disk once). mock_provider + plan-only: no credentials.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-$HOME/.terraform.d/plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"

if [[ $# -gt 0 ]]; then mods=("$@"); else
  mods=(); while IFS= read -r d; do mods+=("${d#"$ROOT"/infra/modules/}"); done < <(
    find "$ROOT/infra/modules" -mindepth 2 -maxdepth 2 -type d | sort | while read -r d; do
      compgen -G "$d/tests/*.tftest.hcl" >/dev/null && echo "$d"; done)
fi

PASS=0; FAIL=0; FAILED=()
for m in "${mods[@]}"; do
  dir="$ROOT/infra/modules/$m"
  printf '== %s\n' "$m"
  if ! ( cd "$dir" && terraform init -input=false -backend=false -no-color </dev/null >/tmp/tftest-init.log 2>&1 ); then
    tail -5 /tmp/tftest-init.log; FAIL=$((FAIL+1)); FAILED+=("$m(init)"); continue
  fi
  if out="$( cd "$dir" && terraform test -no-color </dev/null 2>&1 )"; then
    printf '   %s\n' "$(printf '%s\n' "$out" | grep -E '^Success!')"; PASS=$((PASS+1))
  else
    printf '%s\n' "$out" | grep -E 'run ".*"\.\.\. fail|^Error|Failure!|expected|Test assertion|error_message|Unsupported|Invalid' | head -12 | sed 's/^/   /'
    FAIL=$((FAIL+1)); FAILED+=("$m")
  fi
done
echo "=== terraform test: ${PASS} modules passed, ${FAIL} failed ==="
[[ "$FAIL" -eq 0 ]] || { printf 'failed: %s\n' "${FAILED[*]}" >&2; exit 1; }
