# aws/identity-oidc

Read/write identity split for GitHub Actions (build.mdc §5.1). Keyless OIDC → STS; no
static keys. The read (triagero) role holds `ReadOnlyAccess`. The elevated write (apply)
role is **off by default** (`enable_elevated_role = true` opts in); it is branch-locked,
receives only caller-scoped policies, and is bounded by `permissions_boundary_arn` when
set.

Partition-safe (derives `aws`/`aws-us-gov` via `data.aws_partition`), so the same module works for commercial AWS and AWS GovCloud.

## Compliance
- SOC 2 — CC6.1/CC6.3 (identity & access); ISO 27001 — A.9.2.2
- NIST 800-53 — AC-3, IA-2 (least privilege / identity management)

## Inputs
- `org`, `env`, `github_org`, `github_repo`, `write_policy_arns`, `enable_elevated_role`, `permissions_boundary_arn`, `max_session_duration`, `mandatory_tags`
