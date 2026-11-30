#!/usr/bin/env bash
# tests/semgrep/run.sh — regression test for infra/.semgrep/rules/controls-as-code.yaml.
#
# A Semgrep rule that matches nothing is indistinguishable from a rule that is working, so
# this proves each rule BOTH ways: it fires on a known-bad fixture, and nothing fires on a
# clean control (including secret-named bool/number variables that used to false-positive).
# Skips with exit 0 and a clear message when semgrep is not installed.
#
#   bash tests/semgrep/run.sh
#   SEMGREP=/path/to/semgrep bash tests/semgrep/run.sh
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
# shellcheck source=tests/semgrep/lib.sh
source "$HERE/lib.sh"

if ! sg_available; then
  echo "SKIP: neither semgrep nor a running docker daemon is available. Rules NOT verified."
  exit 0
fi

# Semgrep's built-in default ignore list skips anything under a `tests/` directory, so scanning
# the fixtures in place finds ZERO files and every rule looks broken (or, worse, every rule
# looks "clean"). Copy them to a scratch dir outside the repo; this also keeps the rules'
# repo-relative `infra/modules/**/*.tf` globs resolvable.
SCRATCH="$(mktemp -d)"
trap 'rm -rf "$SCRATCH"' EXIT
cp -R "$HERE/fixtures/bad" "$SCRATCH/bad"
cp -R "$HERE/fixtures/clean" "$SCRATCH/clean"
# The rules path is relative to the scan root (see lib.sh), so each scratch root needs a copy.
for d in bad clean; do
  mkdir -p "$SCRATCH/$d/$(dirname "$RULES_REL")"
  cp "$ROOT/$RULES_REL" "$SCRATCH/$d/$RULES_REL"
done

run() { # $1 = fixture dir name (bad|clean) -> JSON on stdout
  sg "$SCRATCH/$1" --config "$RULES_REL" --json --quiet .
}

FAIL=0
pass() { printf '  PASS: %s\n' "$*"; }
fail() { printf '  FAIL: %s\n' "$*" >&2; FAIL=$((FAIL + 1)); }

echo "=== semgrep rules (version pinned for CI: ${SEMGREP_VERSION}; local: ${SEMGREP_BIN:-docker}) ==="

bad_json="$(run bad)"
clean_json="$(run clean)"

# Guard against the failure mode above: if nothing was scanned, the rest proves nothing.
scanned="$(printf '%s' "$bad_json" | python3 -c "import json,sys; print(len(json.load(sys.stdin)['paths']['scanned']))")"
if [[ "$scanned" -lt 2 ]]; then
  echo "  FAIL: semgrep scanned $scanned fixture file(s), expected 2 (ignore list hiding them?)" >&2
  exit 1
fi

# hits <json> <rule-id-suffix> -> number of findings
hits() { printf '%s' "$1" | python3 -c "
import json, sys
d = json.load(sys.stdin)
print(sum(1 for r in d['results'] if r['check_id'].endswith('$2')))"; }

# rule -> minimum findings the bad fixture must produce
declare -a EXPECT=(
  "gena-ai-no-hardcoded-account-id:1"
  "gena-ai-no-hardcoded-secret:1"
  "gena-ai-no-auto-approve:1"
  "gena-ai-deny-baseline-first:2"
  "gena-ai-sensitive-var-for-tokens:2"
)

for spec in "${EXPECT[@]}"; do
  rule="${spec%%:*}"; want="${spec##*:}"
  got="$(hits "$bad_json" "$rule")"
  if [[ "$got" -ge "$want" ]]; then pass "$rule fires on the bad fixture ($got >= $want)"
  else fail "$rule did NOT fire enough on the bad fixture (got $got, want >= $want)"; fi
done

# the sensitive-var rule must flag the secrets but not db_password/client_secret/bool/number
extra="$(printf '%s' "$bad_json" | python3 -c "
import json, sys
d = json.load(sys.stdin)
print(sum(1 for r in d['results'] if r['check_id'].endswith('sensitive-var-for-tokens')))")"
[[ "$extra" -eq 2 ]] && pass "sensitive-var rule flags exactly the 2 unmarked secrets" \
  || fail "sensitive-var rule flagged $extra (want exactly 2)"

clean_n="$(printf '%s' "$clean_json" | python3 -c "import json,sys; print(len(json.load(sys.stdin)['results']))")"
if [[ "$clean_n" -eq 0 ]]; then pass "clean control produces 0 findings (no false positives)"
else
  fail "clean control produced $clean_n finding(s):"
  printf '%s' "$clean_json" | python3 -c "
import json, sys
for r in json.load(sys.stdin)['results']:
    print('     ', r['check_id'].split('.')[-1], r['path'], r['start']['line'])" >&2
fi

# the repo's own modules must be clean too (rules were calibrated against them)
repo_json="$(sg "$ROOT" --config "$RULES_REL" --json --quiet infra)"
repo_n="$(printf '%s' "$repo_json" | python3 -c "import json,sys; print(len(json.load(sys.stdin)['results']))")"
if [[ "$repo_n" -eq 0 ]]; then pass "infra/ has 0 findings"
else fail "infra/ has $repo_n finding(s) — fix the module or justify a rule change"; fi

if [[ "$FAIL" -gt 0 ]]; then printf -- '--- semgrep rules: %d check(s) FAILED ---\n' "$FAIL" >&2; exit 1; fi
printf -- '--- semgrep rules: all checks passed ---\n'
