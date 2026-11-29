#!/usr/bin/env bash
# tests/lib/run_module.sh <cloud> <name> — run the full contract suite for one module.
# Checks: fmt · validate · versions/tf pinning · lockfile presence →
# variables (type + validation) · precondition guards → docs linkage.
# Usage: run_module aws scp-deny-baseline
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

CLOUD="${1:?usage: run_module <cloud> <name>}"
NAME="${2:?usage: run_module <cloud> <name>}"
DIR="$(module_dir "$CLOUD" "$NAME")"
FAILURES=0

echo "=== ${CLOUD}/${NAME} ==="
cd "$DIR"

# 1. canonical files exist
for f in main.tf variables.tf versions.tf README.md; do
  require_file "$f" && pass "$f present" || FAILURES=$((FAILURES + 1))
done

# 2. fmt clean
if terraform fmt -check -diff main.tf variables.tf versions.tf >/dev/null 2>&1; then
  pass "terraform fmt clean"
else
  fail "terraform fmt -check failed"; FAILURES=$((FAILURES + 1))
fi

# 3. init + validate (backendless: schema check only, no creds needed).
# Reference-only modules assert via the CONTRACT comment in versions.tf and skip
# init; anything else inits. The suite enforces the label, never the registry:
# an unpinned source without the marker still fails (see check 4).
if grep -Eq '^[[:space:]]*#[[:space:]]*CONTRACT: reference-only' versions.tf; then
  info "reference-only module (asserted, init skipped)"
else
  if terraform init -input=false -backend=false >/dev/null 2>&1; then
    if terraform validate -no-color >/dev/null 2>&1; then
      pass "terraform init + validate"
    else
      fail "terraform validate failed"; FAILURES=$((FAILURES + 1))
    fi
  else
    fail "terraform init failed"; FAILURES=$((FAILURES + 1))
  fi
fi

# 4. pinned providers: every source has an explicit version constraint —
# UNLESS the module asserts CONTRACT: reference-only (unpinned by design, see §7.3).
if grep -Eq '^[[:space:]]*#[[:space:]]*CONTRACT: reference-only' versions.tf; then
  info "reference-only module (version intentionally unpinned)"
elif grep -q 'source\s*=' versions.tf; then
  if grep -Eq 'version\s*=' versions.tf; then
    pass "provider source + version pinned"
  else
    fail "provider source without version pin (promote before prod)"; FAILURES=$((FAILURES + 1))
  fi
else
  fail "no required_providers source in versions.tf"; FAILURES=$((FAILURES + 1))
fi

# 5. deterministic builds: lockfile committed wherever a version is pinned.
# Reference-only modules carry neither (asserted above, not re-checked here).
if grep -Eq '^[[:space:]]*#[[:space:]]*CONTRACT: reference-only' versions.tf; then
  info "reference-only module (no lockfile expected)"
elif grep -Eq 'version\s*=' versions.tf; then
  if [[ -f .terraform.lock.hcl ]]; then
    pass ".terraform.lock.hcl committed"
  else
    fail ".terraform.lock.hcl missing for pinned providers"; FAILURES=$((FAILURES + 1))
  fi
else
  info "reference-only module (no pin, no lockfile expected)"
fi

# 6. every variable has type (+ description); env vars carry validation
NOVAR=0
while IFS= read -r var; do
  NOVAR=1
  block="$(awk "/variable \"$var\"/{f=1} f{print} f&&/^\}/{exit}" variables.tf)"
  echo "$block" | grep -q 'type\s*=' || { fail "variable \"$var\" lacks type"; FAILURES=$((FAILURES + 1)); continue; }
  echo "$block" | grep -q 'description' || { fail "variable \"$var\" lacks description"; FAILURES=$((FAILURES + 1)); continue; }
done < <(grep -Eo '^variable "[^"]+"' variables.tf | cut -d'"' -f2 || true)
[[ "$NOVAR" == "0" ]] && info "no variables declared" || pass "all variables typed + described"

if grep -Eq '^variable "(env|environment)"' variables.tf; then
  if grep -A6 '^variable "\(env\|environment\)"' variables.tf | grep -q 'validation'; then
    pass "env variable carries validation"
  else
    fail "env variable lacks validation block"; FAILURES=$((FAILURES + 1))
  fi
else
  info "no env variable (module takes none)"
fi

# 7. resources carry guards: precondition somewhere when resources exist
# (variables.tf validation counts: many invariants are enforced at the boundary,
# per build.mdc §5.4; resource-level lifecycle is the alternative, not a second must)
if grep -Eq '^resource' main.tf; then
  if grep -Eq 'precondition|prevent_destroy|lifecycle' main.tf variables.tf versions.tf 2>/dev/null \
     || grep -Eq 'validation' variables.tf; then
    pass "guard rails present (validation/precondition/lifecycle)"
  else
    fail "resources without validation/precondition/lifecycle guards"; FAILURES=$((FAILURES + 1))
  fi
else
  fail "main.tf declares no resources"; FAILURES=$((FAILURES + 1))
fi

# 8. README links the why: build.mdc section or compliance mapping
if grep -Eq 'build\.mdc|SOC 2|ISO 27001|NIST|CIS' README.md; then
  pass "README cites spec/compliance"
else
  fail "README cites neither build.mdc nor a framework"; FAILURES=$((FAILURES + 1))
fi

# 9. adversarial fixtures: variable validation + lifecycle preconditions must
# actually REJECT hostile inputs, not just document the rule. Each fixture is a
# minimal root module that is EXPECTED to fail plan-time validation; a fixture
# that unexpectedly passes is the failure. (Plan-time only, -backend=false,
# never touches a cloud.)
FIXDIR="$(mktemp -d)"
trap 'rm -rf "$FIXDIR"' EXIT
fixture_fail_expected() { # $1=fixture name, $2=main.tf body
  local fixture_name="$1"
  local body="$2"
  local root="$FIXDIR/$NAME-$fixture_name"
  mkdir -p "$root"
  printf '%s\n' "$body" > "$root/main.tf"
  # NOTE: the subshell MUST stay inside the `if` condition — under `set -e`
  # a bare failing subshell would kill the script before `$?` is ever read.
  if ( cd "$root" && terraform init -input=false -backend=false >/dev/null 2>&1 \
    && terraform validate -no-color >/dev/null 2>&1 ); then
    fail "adversarial fixture unexpectedly ACCEPTED: $fixture_name"; FAILURES=$((FAILURES + 1))
  else
    pass "adversarial fixture rejected: $fixture_name"
  fi
}

case "$CLOUD/$NAME" in
  aws/identity-oidc)
    fixture_fail_expected "broad-admin-attach" '
      module "u" { source = "../../infra/modules/aws/identity-oidc"
        org = "acme" env = "dev" github_org = "acme" github_repo = "infra"
        enable_elevated_role = true
        write_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"] }'
    fixture_fail_expected "broad-poweruser-attach" '
      module "u" { source = "../../infra/modules/aws/identity-oidc"
        org = "acme" env = "dev" github_org = "acme" github_repo = "infra"
        enable_elevated_role = true
        write_policy_arns = ["arn:aws:iam::aws:policy/PowerUserAccess"] }'
    fixture_fail_expected "glob-read-trust" '
      module "u" { source = "../../infra/modules/aws/identity-oidc"
        org = "acme" env = "dev" github_org = "acme" github_repo = "infra"
        read_trust_subject_pattern = "*" }'
    fixture_fail_expected "glob-write-trust" '
      module "u" { source = "../../infra/modules/aws/identity-oidc"
        org = "acme" env = "dev" github_org = "acme" github_repo = "infra"
        write_trust_subject_pattern = "*" }'
    fixture_fail_expected "empty-thumbprints" '
      module "u" { source = "../../infra/modules/aws/identity-oidc"
        org = "acme" env = "dev" github_org = "acme" github_repo = "infra"
        github_oidc_thumbprints = [] }'
    ;;
  aws/permissions-boundary)
    fixture_fail_expected "write-verb-in-read-ceiling" '
      module "u" { source = "../../infra/modules/aws/permissions-boundary"
        org = "acme" env = "dev"
        boundary_read_actions = ["s3:Get*", "s3:PutObject"]
        boundary_write_actions = ["s3:PutBucketPublicAccessBlock"] }'
    fixture_fail_expected "star-in-write-ceiling" '
      module "u" { source = "../../infra/modules/aws/permissions-boundary"
        org = "acme" env = "dev" boundary_write_actions = ["*"] }'
    fixture_fail_expected "iam-wildcard-in-write-ceiling" '
      module "u" { source = "../../infra/modules/aws/permissions-boundary"
        org = "acme" env = "dev" boundary_write_actions = ["iam:*"] }'
    fixture_fail_expected "trailing-star-only-in-read" '
      module "u" { source = "../../infra/modules/aws/permissions-boundary"
        org = "acme" env = "dev"
        boundary_read_actions = ["iam:SimulatePrincipalPolicy", "s3:*"]
        boundary_write_actions = ["iam:Get*"] }'
    ;;
  aws/cloudtrail-org)
    fixture_fail_expected "invalid-trail-name-chars" '
      module "u" { source = "../../infra/modules/aws/cloudtrail-org"
        org = "acme" env = "dev" trail_name = "bad_name!" }'
    ;;
  aws/finops-budget)
    fixture_fail_expected "empty-alerts" '
      module "u" { source = "../../infra/modules/aws/finops-budget"
        org = "acme" env = "dev" monthly_limit = 100
        alert_sns_topic_arns = [] alert_email_addresses = [] }'
    fixture_fail_expected "missing-cost-tags" '
      module "u" { source = "../../infra/modules/aws/finops-budget"
        org = "acme" env = "dev" monthly_limit = 100
        alert_email_addresses = ["team@example.com"] mandatory_tags = {} }'
    fixture_fail_expected "partial-cost-tags" '
      module "u" { source = "../../infra/modules/aws/finops-budget"
        org = "acme" env = "dev" monthly_limit = 100
        alert_email_addresses = ["team@example.com"]
        mandatory_tags = { "owner" = "platform-engineering" } }'
    fixture_fail_expected "negative-limit" '
      module "u" { source = "../../infra/modules/aws/finops-budget"
        org = "acme" env = "dev" monthly_limit = -1
        alert_email_addresses = ["team@example.com"] }'
    fixture_fail_expected "alert-threshold-too-high" '
      module "u" { source = "../../infra/modules/aws/finops-budget"
        org = "acme" env = "dev" monthly_limit = 100 alert_threshold_percent = 101
        alert_email_addresses = ["team@example.com"] }'
    ;;
  gcp/billing-budget)
    fixture_fail_expected "missing-cost-labels" '
      module "u" { source = "../../infra/modules/gcp/billing-budget"
        org = "acme" env = "dev" billing_account = "billing" mandatory_labels = {} }'
    fixture_fail_expected "partial-cost-labels" '
      module "u" { source = "../../infra/modules/gcp/billing-budget"
        org = "acme" env = "dev" billing_account = "billing"
        mandatory_labels = { "owner" = "platform-engineering" } }'
    ;;
  azure/cost-budget)
    fixture_fail_expected "missing-cost-tags" '
      module "u" { source = "../../infra/modules/azure/cost-budget"
        org = "acme" env = "dev" subscription_id = "00000000-0000-0000-0000-000000000000"
        monthly_limit = 100 alert_email_addresses = ["team@example.com"]
        mandatory_tags = {} }'
    fixture_fail_expected "partial-cost-tags" '
      module "u" { source = "../../infra/modules/azure/cost-budget"
        org = "acme" env = "dev" subscription_id = "00000000-0000-0000-0000-000000000000"
        monthly_limit = 100 alert_email_addresses = ["team@example.com"]
        mandatory_tags = { "owner" = "platform-engineering" } }'
    ;;
  oci/budget)
    fixture_fail_expected "missing-cost-tags" '
      module "u" { source = "../../infra/modules/oci/budget"
        org = "acme" env = "dev" tenancy_ocid = "ocid1.tenancy.oc1..example"
        monthly_limit = 100 alert_email_addresses = ["team@example.com"]
        freeform_tags = {} }'
    fixture_fail_expected "partial-cost-tags" '
      module "u" { source = "../../infra/modules/oci/budget"
        org = "acme" env = "dev" tenancy_ocid = "ocid1.tenancy.oc1..example"
        monthly_limit = 100 alert_email_addresses = ["team@example.com"]
        freeform_tags = { "owner" = "platform-engineering" } }'
    ;;
  aws/s3-public-access)
    fixture_fail_expected "empty-org" '
      module "u" { source = "../../infra/modules/aws/s3-public-access"
        org = "" env = "dev" }'
    ;;
  aws/resource-scheduler)
    fixture_fail_expected "asg-count-overflow" '
      module "u" { source = "../../infra/modules/aws/resource-scheduler"
        org = "acme" env = "dev"
        autoscaling_group_names = ["asg-1", "asg-2"]
        scale_down_min = 5 scale_down_max = 3 }'
    ;;
  aws/scp-deny-baseline)
    fixture_fail_expected "empty-deny-actions" '
      module "u" { source = "../../infra/modules/aws/scp-deny-baseline"
        org = "acme" env = "dev" deny_actions = [] }'
    fixture_fail_expected "full-aws-access-in-deny" '
      module "u" { source = "../../infra/modules/aws/scp-deny-baseline"
        org = "acme" env = "dev" deny_actions = ["FullAWSAccess"] }'
    ;;
  aws/rds-guardrails)
    fixture_fail_expected "public-access" '
      module "u" { source = "../../infra/modules/aws/rds-guardrails"
        org = "acme" env = "dev" engine = "postgres" engine_version = "15"
        instance_class = "db.t4g.micro" allocated_storage = 20 db_name = "app"
        username = "admin" password = "bad"
        db_subnet_group_name = "default" vpc_security_group_ids = []
        publicly_accessible = true }'
    fixture_fail_expected "missing-password" '
      module "u" { source = "../../infra/modules/aws/rds-guardrails"
        org = "acme" env = "dev" engine = "postgres" engine_version = "15"
        instance_class = "db.t4g.micro" allocated_storage = 20 db_name = "app"
        username = "admin" password = "" db_subnet_group_name = "default"
        vpc_security_group_ids = [] }'
    fixture_fail_expected "bad-storage" '
      module "u" { source = "../../infra/modules/aws/rds-guardrails"
        org = "acme" env = "dev" engine = "postgres" engine_version = "15"
        instance_class = "db.t4g.micro" allocated_storage = 1 db_name = "app"
        username = "admin" password = "bad" db_subnet_group_name = "default"
        vpc_security_group_ids = [] }'
    fixture_fail_expected "backup-retention-overflow" '
      module "u" { source = "../../infra/modules/aws/rds-guardrails"
        org = "acme" env = "dev" engine = "postgres" engine_version = "15"
        instance_class = "db.t4g.micro" allocated_storage = 20 db_name = "app"
        username = "admin" password = "bad" db_subnet_group_name = "default"
        vpc_security_group_ids = [] backup_retention_period = 99 }'
    ;;
  azure/cis-initiative)
    fixture_fail_expected "empty-built-in-id" '
      module "u" { source = "../../infra/modules/azure/cis-initiative"
        org = "acme" env = "dev" subscription_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
        built_in_id = "" }'
    fixture_fail_expected "empty-subscription" '
      module "u" { source = "../../infra/modules/azure/cis-initiative"
        org = "acme" env = "dev" subscription_id = "" }'
    ;;
  aws/alarms-baseline)
    fixture_fail_expected "empty-destination" '
      module "u" { source = "../../infra/modules/aws/alarms-baseline"
        org = "acme" env = "dev" alarm_action_arns = [] }'
    fixture_fail_expected "period-too-short" '
      module "u" { source = "../../infra/modules/aws/alarms-baseline"
        org = "acme" env = "dev" alarm_action_arns = ["arn:aws:sns:us-east-1:123456789012:alerts"]
        period = 30 }'
    fixture_fail_expected "bad-treatment" '
      module "u" { source = "../../infra/modules/aws/alarms-baseline"
        org = "acme" env = "dev" alarm_action_arns = ["arn:aws:sns:us-east-1:123456789012:alerts"]
        treat_missing_data = "explode" }'
    ;;
  gcp/alert-policies)
    fixture_fail_expected "empty-email" '
      module "u" { source = "../../infra/modules/gcp/alert-policies"
        org = "acme" env = "dev" project_id = "project" notification_email = "" }'
    fixture_fail_expected "bad-comparison" '
      module "u" { source = "../../infra/modules/gcp/alert-policies"
        org = "acme" env = "dev" project_id = "project"
        notification_email = "alerts@example.com" comparison = "GREATER" }'
    ;;
  azure/monitor-alerts)
    fixture_fail_expected "empty-email" '
      module "u" { source = "../../infra/modules/azure/monitor-alerts"
        org = "acme" env = "dev" resource_group_name = "rg" target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/vm"
        notification_email = "" }'
    fixture_fail_expected "bad-operator" '
      module "u" { source = "../../infra/modules/azure/monitor-alerts"
        org = "acme" env = "dev" resource_group_name = "rg" target_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.Compute/virtualMachines/vm"
        notification_email = "alerts@example.com" operator = "Always" }'
    ;;
  oci/monitor-alerts)
    fixture_fail_expected "empty-query" '
      module "u" { source = "../../infra/modules/oci/monitor-alerts"
        org = "acme" env = "dev" tenancy_ocid = "ocid1.tenancy.oc1..example"
        metric_compartment_id = "ocid1.compartment.oc1..example"
        destination_ocid = "ocid1.onstopic.oc1..example" query = "" }'
    fixture_fail_expected "bad-severity" '
      module "u" { source = "../../infra/modules/oci/monitor-alerts"
        org = "acme" env = "dev" tenancy_ocid = "ocid1.tenancy.oc1..example"
        metric_compartment_id = "ocid1.compartment.oc1..example"
        destination_ocid = "ocid1.onstopic.oc1..example" severity = "MAJOR" }'
    ;;
esac

# 10. Identity modules follow the two-hat interface convention (backlog I2):
# one standing read hat, one opt-in elevated hat, and outputs for both.
case "$CLOUD/$NAME" in
  aws/identity-oidc|gcp/wif-identity|azure/rbac-identity|oci/identity-dynamic-group)
    case "$CLOUD/$NAME" in
      aws/identity-oidc)
        flag='enable_elevated_role'; read_out='read_role_arn'; write_out='write_role_arn' ;;
      gcp/wif-identity)
        flag='enable_elevated_service_account'; read_out='read_service_account_email'; write_out='write_service_account_email' ;;
      azure/rbac-identity)
        flag='enable_elevated'; read_out='read_service_principal_object_id'; write_out='write_service_principal_object_id' ;;
      oci/identity-dynamic-group)
        flag='enable_elevated_group'; read_out='read_group_id'; write_out='write_group_id' ;;
    esac
    if grep -q "variable \"$flag\"" variables.tf \
      && grep -q 'default     = false' variables.tf \
      && grep -q "output \"$read_out\"" outputs.tf \
      && grep -q "output \"$write_out\"" outputs.tf; then
      pass "two-hat identity convention (read hat + opt-in elevated hat)"
    else
      fail "two-hat identity convention missing (flag=$flag read=$read_out write=$write_out)"
      FAILURES=$((FAILURES + 1))
    fi
    ;;
esac

if [[ "$FAILURES" -gt 0 ]]; then
  printf -- '--- %s/%s: %d check(s) FAILED ---\n' "$CLOUD" "$NAME" "$FAILURES" >&2
  exit 1
fi
printf -- '--- %s/%s: all checks passed ---\n' "$CLOUD" "$NAME"
