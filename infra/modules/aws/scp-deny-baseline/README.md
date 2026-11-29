# aws/scp-deny-baseline

Deny-by-default Service Control Policy (build.mdc §3.1). The first control applied to any
AWS / AWS GovCloud boundary — removes dangerous IAM/KMS/CloudTrail/org verbs so a fresh
account fails closed.

- **Effect:** `Deny`, `Resource: *`.
- **Partition-safe:** attaches by ID; for GovCloud derive `target_ids`/ARNs via `data "aws_partition"` in the leaf (never hardcode `aws` vs `aws-us-gov`).

## Compliance
- SOC 2 — CC6.1, CC6.6 (logical access), A1.1
- ISO 27001 — A.9 (access control)
- NIST 800-53 — AC-3 (access enforcement), SC-7 (boundary protection)
- CIS AWS Foundations — 1.20 (root access keys), IAM guardrails

## Inputs
- `org`, `env`, `policy_name`, `deny_actions`, `target_ids`, `mandatory_tags`
