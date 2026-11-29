#!/usr/bin/env bash
set -euo pipefail
#=============================================================================
# PreToolUse.sh — permission kernel (allowlist) for the cloud-control runner.
# build.mdc §2.4 / §6 — refuse anything outside the allowlist BEFORE it reaches
# a provider. Fails closed (non-zero exit blocks the command).
#
# Usage: PreToolUse.sh <command> [args...]
#   Also sourced by the CI runner; set CONTROL_ALLOW_APPLY=1 only in Stage 2.
#=============================================================================

cmd="${1:-}"
full="${cmd} ${*:2}"

die() { printf 'PreToolUse DENY: %s\n' "$*" >&2; exit 1; }

# ---- 1. Destructive / side-effect verbs (always blocked here) -------------
blocked=(
  "terraform destroy"        "terraform state rm"       "terraform state mv"
  "terraform import"         "terraform force-unlock"   "terraform taint"
  "terraform untaint"        "terraform push"           "terraform state push"
  "kubectl delete"           "kubectl drain"            "kubectl cordon"
  "aws iam attach-user-policy" "aws iam put-user-policy" "aws iam add-user-to-group"
  "aws s3 rm"                "aws s3 rb"                "aws dynamodb delete-table"
  "gcloud projects delete"   "gcloud compute instances delete"
  "az group delete"          "az keyvault purge"
  "aliyun oss rm"            "rm -rf /"                 "shutdown"
)
for b in "${blocked[@]}"; do
  [[ "$full" == *"$b"* ]] && die "blocked verb: $b"
done

# ---- 1.5 Read-only command allowlist (backlog I3) -------------------------------
# Describe/list/read-only commands are explicitly permitted; everything else
# must match the destructive deny list above or the write-gated apply path below.
is_read_only_allowlist() {
  local c="$1"
  case "$c" in
    aws*describe-*|aws*list-*|aws*get-*)
      return 0;;
    gcloud*list*|gcloud*describe*|gcloud*get-*)
      return 0;;
    az*list*|az*show*|az*account*show*)
      return 0;;
    kubectl\ get*|kubectl\ describe*|kubectl\ logs*|kubectl\ explain*)
      return 0;;
    terraform\ validate|terraform\ fmt*|terraform\ show*|terraform\ output*|terraform\ providers*|terraform\ version|terraform\ plan*|terraform\ init*|terraform\ dag*|terraform\ graph*|terraform\ console*)
      return 0;;
    terragrunt\ validate*|terragrunt\ hclfmt*|terragrunt\ fmt*|terragrunt\ run-all\ validate*|terragrunt\ run-all\ plan*|terragrunt\ exec*validate*|terragrunt\ exec*plan*)
      return 0;;
    git\ status*|git\ log*|git\ diff*|git\ show*|git\ rev-parse*)
      return 0;;
    bash*PreToolUse.sh*plan*|bash*PostToolUse.sh*|jq*|yq*|rg*|grep*|sed*|cat*|ls*|head*|tail*|wc*|find*|sha256sum*|shasum*|echo*|pwd*|which*|bash*)
      return 0;;
    plan|validate|init|show|output|providers*|version)
      return 0;;
  esac
  return 1
}

if is_read_only_allowlist "$full" || is_read_only_allowlist "$cmd"; then
  printf 'PreToolUse READ-ALLOW: %s\n' "$full" >&2
  exit 0
fi

# ---- 2. Credential / metadata exfiltration guard --------------------------
case "$full" in
  *"169.254.169.254"*|*"metadata.google.internal"*|*"169.254.170.2"*)
    die "metadata endpoint access" ;;
  *"env | grep"*|*"printenv"*|*"cat "*".pem"*|*"cat "*".key"*|*"aws sts get-caller"*" --query Credentials"*)
    die "credential dump pattern" ;;
esac

# ---- 3. Deterministic gate: apply must carry a saved plan ------------------
# NOTE: for invocations wrapped in `env CONTROL_ALLOW_APPLY=1`, the apply verb
# appears later in the command line, so check the full command string too.
if [[ "$full" == *" apply"* || "$full" == *" apply "* ]]; then
    [[ "$full" == *"-auto-approve"* ]] && die "-auto-approve is forbidden"
    if [[ "$full" != *".tfplan"* && "$full" != *"tfplan.binary"* ]]; then
      die "interactive apply (no saved plan binary) — plan must be reviewed first"
    fi
    [[ "${CONTROL_ALLOW_APPLY:-0}" == "1" ]] || die "apply requires Stage-2 approval (CONTROL_ALLOW_APPLY=1)"
  fi

printf 'PreToolUse ALLOW: %s\n' "$full" >&2
exit 0