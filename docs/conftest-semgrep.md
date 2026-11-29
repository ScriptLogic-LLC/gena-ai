# Conftest + Semgrep — Advisory DevSecOps Judges (build.mdc §2.5 / §6.3)

These judges are **off by default** (`TG_JUDGE_CONFTEST=false`, `TG_JUDGE_SEMGREP=false`).
Enable them individually via repo CI variables (GitHub: Settings → Variables;
GitLab: Settings → CI/CD → Variables).

## Conftest (OPA policy on `terraform show -json` plan)

**Purpose:** Express fail-closed requirements as Rego rules that are hard to
encode in Semgrep or tflint. Policies live in `infra/.conftest/policies/*.rego`.

### Running Locally

```bash
# Convert saved plan to JSON (no cloud creds needed):
find infra -name tfplan.binary -exec sh -c 'terraform show -json "$1" > "${1%.binary}.json"' _ {} \;

# Evaluate all .rego policies:
conftest test --policy infra/.conftest/policies --all-namespaces <tfplan.json>
```

### GitHub Actions Judge

```yaml
- name: "Policy judge: Conftest (ADVISORY)"
  if: ${{ vars.TG_JUDGE_CONFTEST == 'true' }}
  id: conftest
  continue-on-error: true
  run: |
    echo "## Policy judge: Conftest (ADVISORY)" >> "$GITHUB_STEP_SUMMARY"
    wget -q https://github.com/instrumenta/conftest/releases/download/v1.0.0/conftest_1.0.0_Linux_x86_64.tar.gz -O /tmp/conftest.tar.gz
    tar -xzf /tmp/conftest.tar.gz -C /tmp conftest
    mkdir -p reports
    (cd infra && terragrunt run-all plan -out=tfplan.binary 2>/dev/null || true)
    find infra -name tfplan.binary -exec sh -c 'terraform show -json "$1" > "${1%.binary}.json"' _ {} \; 2>/dev/null || true
    find infra -name tfplan.json -exec /tmp/conftest test --policy infra/.conftest/policies --all-namespaces {} \; 2>&1 | tee reports/conftest.out || true
    echo "Conftest complete (advisory)." >> "$GITHUB_STEP_SUMMARY"
```

### What the Policies Do (in `infra/.conftest/policies/controls-as-code.rego`)

- **Deny**: S3 bucket with public ACL (`public-read`, `public-read-write`)
- **Deny**: IAM policy with wildcard action `*`
- **Warn**: Resource missing mandatory tag (`owner`, `cost-center`, `data-classification`, `compliance`)
- **Warn**: FinOps budget using `required_tags` that fails to require all four root
  mandatory tags (the C3 tagging contract; the module-level `precondition` is the hard
  gate, this policy is the plan-JSON mirror)
- **Warn**: FinOps budget with `allow_unattributed = true` (C4 exception — must be an
  explicit, reviewable leaf decision; only the budget resources are count-gated off,
  the required-tags contract stays enforced)
- **Warn**: KMS key without rotation enabled
- **Pass**: Deny baseline SCP present
- **Pass**: Read-only (triagero) role present

### Why Conftest?

Some rules cannot be expressed reliably as Semgrep HCL patterns (e.g. absence
of mandatory tags, or `prevent_destroy` on irreversible resources). Conftest
evaluates the Terraform plan JSON and surfaces these gaps.

### GitLab CI Judge

```yaml
- |
  if [ "${TG_JUDGE_CONFTEST:-false}" = "true" ]; then
    echo "## Policy judge: Conftest (ADVISORY)"
    curl -sSL -o /tmp/conftest.tar.gz https://github.com/instrumenta/conftest/releases/download/v1.0.0/conftest_1.0.0_Linux_x86_64.tar.gz
    tar -xzf /tmp/conftest.tar.gz -C /tmp conftest
    (cd infra && terragrunt run-all plan -out=tfplan.binary 2>/dev/null || true)
    find infra -name tfplan.binary -exec sh -c 'terraform show -json "$1" > "${1%.binary}.json"' _ {} \; 2>/dev/null || true
    find infra -name tfplan.json -exec /tmp/conftest test --policy infra/.conftest/policies --all-namespaces {} \; 2>&1 | tee reports/conftest.out || true
  else
    echo "## Policy judge: Conftest (SKIPPED — TG_JUDGE_CONFTEST=false)"
  fi
```

### Enabling Conftest

```bash
# GitHub: Settings → Secrets and variables → Actions → Variables → key: TG_JUDGE_CONFTEST, value: true
# GitLab: Settings → CI/CD → Variables → key: TG_JUDGE_CONFTEST, value: true
