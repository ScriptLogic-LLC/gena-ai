# aws/s3-public-access

Fail-closed S3 public exposure controls (build.mdc §3.1): blocks public ACLs/policies at the account level and enforces an AWS-managed Config rule that flags any public-read bucket.

## Compliance
- SOC 2 — CC6.1, CC6.6; ISO 27001 — A.9.4 (system & application access control)
- NIST 800-53 — AC-4, SC-7; CIS AWS Foundations — 2.1.3/2.1.4 (block public access)

## Inputs
- `org`, `env`, `mandatory_tags`
