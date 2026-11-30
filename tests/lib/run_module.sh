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

# 9. Adversarial behaviour is tested natively, not here. The old inline
# `fixture_fail_expected` bodies (40 of them) were single-line `module "u" { a = 1 b = 2 }`
# blocks, which Terraform rejects as a SYNTAX error; the harness treated any
# init/validate failure as "rejected", so every PASS proved nothing and the
# modules' own rules were never reached. Hostile inputs now live in each module's
# tests/*.tftest.hcl (`expect_failures`, mock_provider, plan-only) and run in
# check 11 below. A module that declares validation/precondition rules but ships
# no tftest is surfaced here so the gap stays visible.
if grep -Eq 'validation \{|precondition \{|postcondition \{' main.tf variables.tf 2>/dev/null \
   && ! compgen -G "tests/*.tftest.hcl" >/dev/null; then
  info "has validation/precondition rules but no tests/*.tftest.hcl (untested rules)"
fi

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

# 11. Native `terraform test` fixtures (mock_provider, plan-only, no creds).
# Runs any tests/*.tftest.hcl shipped with the module; modules without one are
# unaffected. This is the per-resource layer above the structural gates.
if compgen -G "tests/*.tftest.hcl" >/dev/null; then
  if tf_out="$(terraform test -no-color 2>&1)"; then
    pass "terraform test ($(printf '%s\n' "$tf_out" | grep -Eo '[0-9]+ passed' | head -1))"
  else
    printf '%s\n' "$tf_out" >&2
    fail "terraform test failed"; FAILURES=$((FAILURES + 1))
  fi
fi

if [[ "$FAILURES" -gt 0 ]]; then
  printf -- '--- %s/%s: %d check(s) FAILED ---\n' "$CLOUD" "$NAME" "$FAILURES" >&2
  exit 1
fi
printf -- '--- %s/%s: all checks passed ---\n' "$CLOUD" "$NAME"
