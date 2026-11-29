# aws/s3-object-lock

Immutable/retained storage (backlog G1 / build.mdc §3.1): a WORM bucket — object lock
(COMPLIANCE mode), versioning, SSE-S3, and a public-access block.

## Compliance
- SOC 2 — CC6.7; ISO 27001 — A.12; NIST 800-53 — CP-9, MP-4; HIPAA — 164.312(c)(1)

## Inputs
- `org`, `env`, `bucket_name`
- optional: `retention_days`