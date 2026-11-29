# aws/cloudtrail-org

Organization-wide audit logging (build.mdc §3.1 / SOC 2 CC7.2). Creates a multi-region org
trail with log-file validation — the exact change dave.io shows for "CloudTrail is not
enabled across all regions" (`is_multi_region_trail = true` +
`enable_log_file_validation = true`) — writing to an immutable, KMS-encrypted, versioned
S3 bucket with retention.

Deploy once, in the management account.

## Compliance
- SOC 2 — CC7.2 (system ops); ISO 27001 — A.12.4 (logging/monitoring)
- NIST 800-53 — AU-2, AU-9

## Inputs
- `org`, `env`, `trail_name`, `bucket_name`, `kms_deletion_window_in_days`, `log_retention_days`, `mandatory_tags`
