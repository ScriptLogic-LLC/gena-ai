# Judges — Modular DevSecOps Pipeline (build.mdc §2.5 / §6.3)

This document explains every judge that runs in the plan stage of the two-stage
CI pipeline (`.github/workflows/controls-plan-apply.yml` / `.gitlab/ci/defaults.yml`).

## Quick Start: Enabling Judges

### GitHub Actions (5 minutes)

1. Go to **Settings → Secrets and variables → Actions → Variables**
2. Add the following repository variables:

```text
TG_JUDGE_TFLINT=true
TG_JUDGE_CHECKOV=true
TG_JUDGE_TRIVY=true
TG_JUDGE_SEMGREP=true
TG_JUDGE_TRUFFLEHOG=true
TG_JUDGE_CONFTEST=true
TG_JUDGE_TERRATEST=true
```

3. Push a change to `main` — the pipeline will run with all judges enabled.

### GitLab CI (5 minutes)

1. Go to **Settings → CI/CD → Variables**
2. Add the following variables:

```text
TG_JUDGE_TFLINT=true
TG_JUDGE_CHECKOV=true
TG_JUDGE_TRIVY=true
TG_JUDGE_SEMGREP=true
TG_JUDGE_TRUFFLEHOG=true
TG_JUDGE_CONFTEST=true
TG_JUDGE_TERRATEST=true
```

3. Push a change to any branch — the pipeline will run with all judges enabled.

## Enabling Judges: Step-by-Step

### 1. Enable the gating judges (always on by default)

```bash
# GitHub: Settings → Secrets and variables → Actions → Variables → Add variable
# GitLab: Settings → CI/CD → Variables → Add variable

# Enable the two gating judges:
TG_JUDGE_TFLINT=true
TG_JUDGE_CHECKOV=true
```

### 2. Enable advisory judges one at a time

Start with the highest-ROI judge first:

```bash
# 1. Secret scanning (TruffleHog) — catchphish/keys in git history
TG_JUDGE_TRUFFLEHOG=true

# 2. IaC + container scanning (Trivy)
TG_JUDGE_TRIVY=true

# 3. Custom SAST rules (Semgrep)
TG_JUDGE_SEMGREP=true

# 4. OPA policies on plan JSON (Conftest)
TG_JUDGE_CONFTEST=true

# 5. Real-AWS integration tests (Terratest)
TG_JUDGE_TERRATEST=true  # requires AWS dev account
```

### 2. Verify via the UI

- **GitHub**: Check the "advisory-<run_id>" artifact after a plan run
- **GitLab**: Check the `reports/` directory in the job artifacts
- **Terratest**: Check `reports/terratest.out` for deployment results

## Judge Details

### tflint (GATING)
- **What it does**: Runs `tflint init` + `--module` against all 34 validated modules (the count `tests/run_all.sh` reports)
- **Fails the pipeline** on any error
- **Uses**: `.tflint.hcl` (preset = recommended + cloud rulesets)
- **Why it matters**: Catches formatting, deprecation, and provider-misuse errors before they reach Checkov or the runner

### Checkov (GATING)
- **What it runs**: Pinned `bridgecrew/checkov@sha256:68da9ede...` with `--config-file .checkov.yml`
- **Scans**: `-d /tf/infra/modules` every module directory
- **No `--soft-fail`**: unlisted findings block the merge
- **8 intentional skips**: live in `.checkov.yml skip-check` with written reasons
- **Why it matters**: The calibrated security gate; 44 passed / 8 intentional skips (from `.checkov.yml` calibration header, BASELINED 2026-11-26)

### Trivy (ADVISORY)
- **What it runs**: `aquasec/trivy-action` against `./infra/modules`
- **Scans**: config (IaC) + container images referenced in CI runner
- **Outputs**: SARIF; never blocks the build
- **Why it matters**: Defense-in-depth — catches image vulns and config issues Checkov may miss

### Semgrep (ADVISORY)
- **What it runs**: `returntocorp/semgrep-action` with `>returntocorp/semgrep-hcl`
- **Can be extended** with `.infra/.semgrep/rules/controls-as-code.yaml`
- **Outputs**: SARIF; never blocks
- **Why it matters**: Custom HCL rules (no-hardcoded-account-id, etc.)

### Conftest (ADVISORY)
- **What it does**: Downloads `conftest_1.0.0_Linux_x86_64`, runs against every plan JSON
- **Policies live** in `infra/.conftest/policies/*.rego`
- **Evaluates**: `terraform show -json tfplan.binary` output
- **Why it matters**: Express fail-closed rules as Rego that are hard in Semgrep (e.g. mandatory tag presence, taggable resource checks)

### Terratest (ADVISORY, needs AWS dev creds)
- **What it runs**: `go test -v -timeout 30m ./...` in `test/terratest/`
- **Deploys**: **real** resources to a dev AWS account
- **3 tests**: `TestSCPDenyBaseline`, `TestCloudTrailOrg`, `TestIdentityOIDC`
- **Why it matters**: Validates actual cloud behavior; cannot run without valid AWS credentials limited to a dev account only

## Current oversight reality (grounded from the filesystem, 2026-11-28)

| Oversight | Result today |
| --- | --- |
| `run_all.sh` (our contract suite — LAST reviewer) | 34 modules / 41 leafs pass |
| `tflint` (GATING, default ON) | loops `infra/modules/*/*` via `.tflint.hcl` in both CIs; skips disabled modules from the registry |
| `Checkov` (GATING, default ON) | 44 passing / 8 intentional skips (`.checkov.yml` calibration header, BASELINED 2026-11-26); flags are *not* soft-fail |
| `conftest` / `semgrep` / `trivy` / `trufflehog` / `infracost` | advisory or documented-skip; never gate the build |
| Commit gate for any budget module | plan fails if `required_tags` are not all present (C3); plan fails if only a subset of tags is supplied (C4 partial fixtures); `allow_unattributed=true` is the only way to render a null budget evidence ID |

## What it takes to tighten things up (so claims don't drift from gibberish)

1. **The tflint gate is already on** — the drift was in these docs, not the code. Keep the
   "34 modules / 41 leafs" count in `run_all.sh` synced with `docs/README.md` §10 and this table.
2. **Conftest/Semgrep promotion** — convert the tagging rule from a plan-JSON mirror
   (conftest — advisory) into a build-ready `.rego` policy that fails the pipeline — the
   module-level `precondition` is already the hard gate, so promotion cost is only doc + CI toggle.
3. **Rematerialize this table from CI output** — make `run_all.sh` print the module/leaf counts
   it just validated and paste those numbers here verbatim, instead of maintaining a prose count by hand.
4. **Keep the FinOps tag forms honest per provider** — AWS native `tags`, OCI `freeform_tags`,
   GCP/Azure evidence outputs. Any future provider tag claim should be validated against the
   provider schema (as this one was) before it lands in docs.

## Enabling a Judge (one-liner)

```bash
# GitHub: Settings → Secrets and variables → Actions → Variables → key/value pair
# GitLab: Settings → CI/CD → Variables → key/value pair

# Example: enable everything
TG_JUDGE_TFLINT=true
TG_JUDGE_CHECKOV=true
TG_JUDGE_TRIVY=true
TG_JUDGE_SEMGREP=true
TG_JUDGE_TRUFFLEHOG=true
TG_JUDGE_CONFTEST=true
TG_JUDGE_TERRATEST=true
```

## What to Watch After Enabling

- Check the **SARIF artifacts** uploaded to the run: `trivy-results.sarif`, `semgrep-results.sarif`, `reports/conftest.out`
- For Terratest: inspect `reports/terratest.out` — it deploys real resources; failures mean a resource configuration issue in the dev account
- If a judge consistently flags false positives, add the finding ID to the `.checkov.yml skip-check` list (with written reason) or adjust the Semgrep / Conftest rule

## Troubleshooting

- **Conftest: `command not found`** — ensure the download URL matches your arch; the template uses `v1.0.0_Linux_x86_64.tar.gz`
- **Semgrep: `no rules match`** — check `.infra/.semgrep/rules/controls-as-code.yaml` patterns; they are prefix-matched against `.tf` files in `infra/modules/`
- **Terratest: `context canceled`** — the dev account credentials may have timed out; re-run with fresh OIDC or AWS env vars
- **All judges: `continue-on-error: true`** means no judge ever blocks the pipeline by itself; only gating judges (tflint, Checkov) can fail the build
