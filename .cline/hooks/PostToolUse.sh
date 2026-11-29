#!/usr/bin/env bash
set -euo pipefail
#=============================================================================
# PostToolUse.sh — audit trail for the cloud-control runner (build.mdc §2.6).
# Appends one JSONL record per tool call: who asked, what ran, when, and the
# plan id. Linked back to the approved plan for GRC evidence.
#=============================================================================

log="${CONTROL_AUDIT_LOG:-/tmp/controls-audit.jsonl}"
ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
actor="${CONTROL_ACTOR:-local}"
plan_id="${CONTROL_PLAN_ID:-unknown}"
git_sha="${GITHUB_SHA:-${CI_COMMIT_SHA:-${CONTROL_GIT_SHA:-n/a}}}"

# JSON-encode the command safely; fall back to a bare string if jq is missing.
if command -v jq >/dev/null 2>&1; then
  rec="$(jq -nc --arg ts "$ts" --arg actor "$actor" --arg plan "$plan_id" \
       --arg sha "$git_sha" --arg cmd "${*:-}" \
       '{ts:$ts, actor:$actor, plan:$plan, git_sha:$sha, command:$cmd}')"
else
  rec="{\"ts\":\"${ts}\",\"actor\":\"${actor}\",\"plan\":\"${plan_id}\",\"git_sha\":\"${git_sha}\",\"command\":\"${*:-}\"}"
fi

printf '%s\n' "$rec" >> "$log"
printf 'PostToolUse audited: %s\n' "${*:-}" >&2