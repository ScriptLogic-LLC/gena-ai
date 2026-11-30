#!/usr/bin/env bash
# tests/hooks/post_tool_use_test.sh — regression tests for the audit-trail hook.
# Covers build.mdc §2.6: PostToolUse.sh appends ONE JSONL record per tool call
# (who / when / what / plan / git-sha) so every plan-stage action is linked back
# to the approved plan for GRC evidence. Mirrors tests/hooks/pre_tool_use_test.sh
# style: PASS/FAIL per check, nonzero exit on any failure.
set -euo pipefail

HOOK="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/.cline/hooks/PostToolUse.sh"
FAILURES=0

# Hermetic: the hook reads these from the environment, and CI runners set some of them
# (GitHub always sets GITHUB_SHA, which outranks CI_COMMIT_SHA and CONTROL_GIT_SHA). Without
# this, checks 4 and 6 passed locally but failed on GitHub. Each check sets what it needs.
unset GITHUB_SHA CI_COMMIT_SHA CONTROL_GIT_SHA CONTROL_ACTOR CONTROL_PLAN_ID CONTROL_AUDIT_LOG

TMPDIR_TEST="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_TEST"' EXIT

pass() { printf '  PASS: %s\n' "$*"; }
fail() { printf '  FAIL: %s\n' "$*" >&2; FAILURES=$((FAILURES + 1)); }

# run_hook <logfile> [args...] — invoke the hook with an isolated audit log.
run_hook() {
  local log="$1"; shift
  CONTROL_AUDIT_LOG="$log" bash "$HOOK" "$@" >/dev/null 2>&1
}

echo '=== PostToolUse audit trail ==='

# 1. Appends one JSON line per call (not overwrite, not duplicate).
LOG="$TMPDIR_TEST/audit.jsonl"
run_hook "$LOG" terraform plan -out=tfplan.binary
run_hook "$LOG" terraform validate
run_hook "$LOG" terragrunt run-all plan
n=$(wc -l < "$LOG" | tr -d ' ')
if [[ "$n" == "3" ]]; then
  pass "appends one record per call (3 calls → 3 lines)"
else
  fail "expected 3 JSONL lines, got $n"
fi

# 2. Emits valid JSON object(s) with the five contract fields.
if command -v jq >/dev/null 2>&1; then
  if jq -e -s 'all(.[]; has("ts") and has("actor") and has("plan") and has("git_sha") and has("command"))' "$LOG" >/dev/null 2>&1; then
    pass "every record is a JSON object with ts/actor/plan/git_sha/command"
  else
    fail "record missing contract fields (ts/actor/plan/git_sha/command)"
  fi
else
  # No-jq fallback path in PostToolUse.sh emits a bare JSON-shaped string;
  # verify the keys are present textually.
  if grep -q '"ts":' "$LOG" && grep -q '"actor":' "$LOG" && grep -q '"plan":' "$LOG" && grep -q '"git_sha":' "$LOG" && grep -q '"command":' "$LOG"; then
    pass "every record carries ts/actor/plan/git_sha/command (no-jq fallback)"
  else
    fail "record missing contract fields (no-jq fallback)"
  fi
fi

# 3. Command is captured verbatim, joined with spaces.
LOG2="$TMPDIR_TEST/cmd.jsonl"
run_hook "$LOG2" aws ec2 describe-instances --region us-east-1
if grep -q 'aws ec2 describe-instances --region us-east-1' "$LOG2"; then
  pass "command captured verbatim"
else
  fail "command not captured verbatim"
fi

# 4. Env overrides are honoured: actor / plan / git-sha.
LOG3="$TMPDIR_TEST/env.jsonl"
CONTROL_AUDIT_LOG="$LOG3" CONTROL_ACTOR="ci-runner" CONTROL_PLAN_ID="plan-123" CONTROL_GIT_SHA="abc1234" bash "$HOOK" plan run >/dev/null 2>&1
if grep -q '"actor":"ci-runner"' "$LOG3" && grep -q '"plan":"plan-123"' "$LOG3" && grep -q '"git_sha":"abc1234"' "$LOG3"; then
  pass "CONTROL_ACTOR / CONTROL_PLAN_ID / CONTROL_GIT_SHA overrides honoured"
else
  fail "env overrides not reflected in record"
fi

# 5. GITHUB_SHA takes precedence over CI_COMMIT_SHA (GitHub CI wins).
LOG4="$TMPDIR_TEST/sha.jsonl"
CONTROL_AUDIT_LOG="$LOG4" GITHUB_SHA="gh-sha" CI_COMMIT_SHA="gl-sha" bash "$HOOK" plan run >/dev/null 2>&1
if grep -q '"git_sha":"gh-sha"' "$LOG4"; then
  pass "GITHUB_SHA precedence over CI_COMMIT_SHA"
else
  fail "GITHUB_SHA did not take precedence over CI_COMMIT_SHA"
fi

# 6. CI_COMMIT_SHA is used when GITHUB_SHA is unset (GitLab CI).
LOG5="$TMPDIR_TEST/gl.jsonl"
CONTROL_AUDIT_LOG="$LOG5" CI_COMMIT_SHA="gl-sha-only" bash "$HOOK" plan run >/dev/null 2>&1
if grep -q '"git_sha":"gl-sha-only"' "$LOG5"; then
  pass "CI_COMMIT_SHA used when GITHUB_SHA unset"
else
  fail "CI_COMMIT_SHA not used when GITHUB_SHA unset"
fi

# 7. Defaults: actor=local, plan=unknown, git_sha=n/a.
LOG6="$TMPDIR_TEST/defaults.jsonl"
env -u GITHUB_SHA -u CI_COMMIT_SHA -u CONTROL_GIT_SHA -u CONTROL_ACTOR -u CONTROL_PLAN_ID \
  CONTROL_AUDIT_LOG="$LOG6" bash "$HOOK" plan run >/dev/null 2>&1
if grep -q '"actor":"local"' "$LOG6" && grep -q '"plan":"unknown"' "$LOG6" && grep -q '"git_sha":"n/a"' "$LOG6"; then
  pass "defaults actor=local plan=unknown git_sha=n/a"
else
  fail "defaults not applied"
fi

# 8. ts is a UTC ISO-8601 timestamp (YYYY-MM-DDTHH:MM:SSZ).
if grep -Eq '"ts":"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z"' "$LOG6"; then
  pass "ts is UTC ISO-8601"
else
  fail "ts is not UTC ISO-8601"
fi

# 9. Empty invocation still audits (no crash, one record, empty command).
LOG7="$TMPDIR_TEST/empty.jsonl"
: > "$LOG7"
CONTROL_AUDIT_LOG="$LOG7" bash "$HOOK" >/dev/null 2>&1
if [[ -s "$LOG7" ]] && grep -q '"command":""' "$LOG7"; then
  pass "empty command still appends a record"
else
  fail "empty command did not append a record"
fi

# 10. Works when the log file does not exist yet (creates it).
LOG8="$TMPDIR_TEST/fresh.jsonl"
rm -f "$LOG8"
run_hook "$LOG8" git status
if [[ -f "$LOG8" ]] && grep -q 'git status' "$LOG8"; then
  pass "creates audit log when missing"
else
  fail "audit log not created"
fi

# 11. Quotes / special characters do not corrupt the JSON line.
LOG9="$TMPDIR_TEST/escape.jsonl"
run_hook "$LOG9" 'echo "hello" & bye'
if command -v jq >/dev/null 2>&1; then
  if jq -e -s 'all(.[]; .command == "echo \"hello\" & bye")' "$LOG9" >/dev/null 2>&1; then
    pass "quotes/ampersand escaped (valid JSON, command intact)"
  else
    fail "special characters corrupted the JSON record"
  fi
else
  if grep -q 'echo' "$LOG9"; then
    pass "special characters present (no-jq fallback path)"
  else
    fail "special characters lost (no-jq fallback path)"
  fi
fi

# 12. Exit code is 0 on success (audit must never block the pipeline).
if CONTROL_AUDIT_LOG="$TMPDIR_TEST/exit.jsonl" bash "$HOOK" plan run >/dev/null 2>&1; then
  pass "exits 0 on success (never blocks CI)"
else
  fail "hook exited nonzero on success"
fi

if [[ "$FAILURES" -gt 0 ]]; then
  printf -- '--- PostToolUse: %d check(s) FAILED ---\n' "$FAILURES" >&2
  exit 1
fi
printf -- '--- PostToolUse: all checks passed ---\n'
