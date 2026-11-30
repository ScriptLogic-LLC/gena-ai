#!/usr/bin/env bash
# tests/hooks/pre_tool_use_test.sh — regression tests for the command allowlist kernel.
# Covers backlog I3: read-only allowlist permits describe/list commands and the
# deterministic-plan path, while destructive or unapproved write verbs fail closed.
set -euo pipefail

HOOK="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/.cline/hooks/PreToolUse.sh"
FAILURES=0

# Hermetic: a CONTROL_ALLOW_APPLY=1 inherited from the caller (e.g. a stage-2 shell) would turn
# the "apply without approval gate" check into an allow. Checks that need it set it explicitly.
unset CONTROL_ALLOW_APPLY

assert_allow() {
  local desc="$1"; shift
  if bash "$HOOK" "$@" >/dev/null 2>&1; then
    printf '  PASS: %s\n' "$desc"
  else
    printf '  FAIL: expected ALLOW: %s\n' "$desc" >&2
    FAILURES=$((FAILURES + 1))
  fi
}

assert_deny() {
  local desc="$1"; shift
  if bash "$HOOK" "$@" >/dev/null 2>&1; then
    printf '  FAIL: expected DENY: %s\n' "$desc" >&2
    FAILURES=$((FAILURES + 1))
  else
    printf '  PASS: %s\n' "$desc"
  fi
}

echo '=== PreToolUse allowlist ==='

# Read-only / describe-list commands.
assert_allow "AWS describe" aws ec2 describe-instances
assert_allow "AWS list" aws iam list-users
assert_allow "AWS get" aws sts get-caller-identity
assert_allow "GCP list" gcloud projects list
assert_allow "GCP describe" gcloud projects describe example-project
assert_allow "Azure list" az group list
assert_allow "Azure show" az account show
assert_allow "kubectl get" kubectl get pods
assert_allow "kubectl describe" kubectl describe configmap example
assert_allow "terraform validate" terraform validate
assert_allow "terraform plan" terraform plan -out=tfplan.binary
assert_allow "terragrunt validate" terragrunt validate
assert_allow "terragrunt run-all plan" terragrunt run-all plan
assert_allow "git status" git status
assert_allow "CI self-check" bash .cline/hooks/PreToolUse.sh plan

# Deterministic-gate write path remains allowed only with saved plan + approval.
if CONTROL_ALLOW_APPLY=1 bash "$HOOK" terraform apply tfplan.binary >/dev/null 2>&1; then
  printf '  PASS: approved bare apply\n'
else
  printf '  FAIL: expected ALLOW: approved bare apply\n' >&2
  FAILURES=$((FAILURES + 1))
fi

# Destructive or unapproved writes fail closed.
assert_deny "destroy" terraform destroy
assert_deny "import" terraform import aws_s3_bucket.example id
assert_deny "state remove" terraform state rm aws_s3_bucket.example
assert_deny "force-unlock" terraform force-unlock LOCK_ID
assert_deny "interactive apply" terraform apply
assert_deny "auto-approve apply" env CONTROL_ALLOW_APPLY=1 terraform apply tfplan.binary -auto-approve
assert_deny "terraform auto-approve apply" env CONTROL_ALLOW_APPLY=1 terraform apply tfplan.binary --auto-approve=true
assert_deny "apply without approval gate" terraform apply tfplan.binary
assert_deny "metadata endpoint" curl http://169.254.169.254/latest/meta-data
assert_deny "kubectl delete" kubectl delete pod example

if [[ "$FAILURES" -gt 0 ]]; then
  printf -- '--- PreToolUse: %d check(s) FAILED ---\n' "$FAILURES" >&2
  exit 1
fi
printf -- '--- PreToolUse: all checks passed ---\n'
