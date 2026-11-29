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

# ---- 2. Credential / metadata exfiltration guard --------------------------
case "$full" in
  *"169.254.169.254"*|*"metadata.google.internal"*|*"169.254.170.2"*)
    die "metadata endpoint access" ;;
  *"env | grep"*|*"printenv"*|*"cat "*".pem"*|*"cat "*".key"*|*"aws sts get-caller"*" --query Credentials"*)
    die "credential dump pattern" ;;
esac

# ---- 3. Deterministic gate: apply must carry a saved plan ------------------
if [[ "$cmd" == "terraform" || "$cmd" == "terragrunt" ]]; then
  if [[ "$full" == *" apply"* || "$full" == *" apply "* || "$full" == " apply"* ]]; then
    [[ "$full" == *"-auto-approve"* ]] && die "-auto-approve is forbidden"
    if [[ "$full" != *".tfplan"* && "$full" != *"tfplan.binary"* ]]; then
      die "interactive apply (no saved plan binary) — plan must be reviewed first"
    fi
    [[ "${CONTROL_ALLOW_APPLY:-0}" == "1" ]] || die "apply requires Stage-2 approval (CONTROL_ALLOW_APPLY=1)"
  fi
fi

printf 'PreToolUse ALLOW: %s\n' "$full" >&2
exit 0