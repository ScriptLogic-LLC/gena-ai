# Admin Operations Guide (build.mdc §8 / §7.1)

This document explains the operational aspects of running the Controls-as-Code engine
for devops and infra managers.

## CI Judge Toggles

Each judge in the plan stage is independently toggleable via repo-level CI variables.

### GitHub Actions
Settings → Secrets and variables → Actions → Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `TG_JUDGE_TFLINT` | `true` | Lint judge (GATING) |
| `TG_JUDGE_CHECKOV` | `true` | Security judge (GATING) |
| `TG_JUDGE_TRIVY` | `false` | IaC + container image advisory |
| `TG_JUDGE_SEMGREP` | `false` | SAST advisory |
| `TG_JUDGE_TRUFFLEHOG` | `false` | Secret scan advisory |
| `TG_JUDGE_CONFTEST` | `false` | OPA policy on plan JSON advisory |
| `TG_JUDGE_TERRATEST` | `false` | Real-AWS integration test advisory |

### GitLab CI
Settings → CI/CD → Variables (same variable names).

### Via `env.example`

```bash
# ---- Modular DevSecOps judges (CI pipeline, plan stage) ----
# Each judge is independently toggleable. Gating judges default to ON; advisory
# judges default to OFF. Set to "false" to disable a gating judge, or "true"
# to enable an advisory judge. These are read as repo/CI variables, not shell
# exports — but are documented here for reference.
#
# GitHub: Settings → Secrets and variables → Actions → Variables
# GitLab: Settings → CI/CD → Variables
#
# TG_JUDGE_TFLINT=true          # lint (GATING — fails build on error)
# TG_JUDGE_CHECKOV=true         # security (GATING — fails build on error)
# TG_JUDGE_TRIVY=false          # IaC + container (ADVISORY — never blocks)
# TG_JUDGE_SEMGREP=false        # SAST (ADVISORY — never blocks)
# TG_JUDGE_TRUFFLEHOG=false     # secret scan (ADVISORY — never blocks)
