#!/usr/bin/env bash
# tests/ci/judge_resolution_negative.sh — prove judge_resolution_test.py can FAIL.
# A checker that has only ever passed proves nothing, so this applies four realistic mistakes
# to a COPY of the workflow and requires the checker to reject every one. The real workflow is
# never modified.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
WF="$ROOT/.github/workflows/controls-plan-apply.yml"
BACKUP="$(mktemp)"
cp "$WF" "$BACKUP"
trap 'cp "$BACKUP" "$WF"; rm -f "$BACKUP"' EXIT   # always restore, even on Ctrl-C

FAIL=0
expect_rejected() { # $1 = description, $2 = perl substitution applied to the workflow
  cp "$BACKUP" "$WF"
  perl -0pi -e "$2" "$WF"
  if cmp -s "$BACKUP" "$WF"; then
    printf '  FAIL: mutation did not change the file (test bug): %s\n' "$1" >&2; FAIL=$((FAIL + 1)); return
  fi
  if python3 "$HERE/judge_resolution_test.py" >/dev/null 2>&1; then
    printf '  FAIL: checker ACCEPTED a broken workflow: %s\n' "$1" >&2; FAIL=$((FAIL + 1))
  else
    printf '  PASS: checker rejects: %s\n' "$1"
  fi
}

echo "=== judge_resolution_test.py must reject broken workflows ==="
expect_rejected "a dispatch input with a default (would mask the repo variable)" \
  's/(TG_JUDGE_SEMGREP:\n\s+description:[^\n]*\n\s+required: false\n)/$1        default: "false"\n/'
expect_rejected "a gating judge whose built-in default flipped to 'false'" \
  's/vars\.TG_JUDGE_CONFTEST \|\| \x27true\x27/vars.TG_JUDGE_CONFTEST || \x27false\x27/'
expect_rejected "a step that still reads vars.* instead of the resolved env" \
  's/env\.JUDGE_TRIVY == /vars.TG_JUDGE_TRIVY == /'
expect_rejected "the manual input dropped from the resolution chain" \
  's/inputs\.TG_JUDGE_TFLINT \|\| //'

if [[ "$FAIL" -gt 0 ]]; then printf -- '--- negative checks: %d FAILED ---\n' "$FAIL" >&2; exit 1; fi
printf -- '--- negative checks: all passed ---\n'
