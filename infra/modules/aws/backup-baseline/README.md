# aws/backup-baseline

Backup with vault lock (backlog G2 / build.mdc §3.1): a locked (WORM) AWS Backup vault plus
a daily backup plan. Retention is immutable once the vault lock is applied.

## Compliance
- SOC 2 — CC7.2; ISO 27001 — A.12; NIST 800-53 — CP-9, CP-10; HIPAA — 164.308(a)(7)

## Inputs
- `org`, `env`
- optional: `changeable_for_days`, `max_retention_days`, `min_retention_days`, `schedule`,
  `retention_days`