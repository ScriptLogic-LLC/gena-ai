# aws/securityhub-baseline

Threat-detection coverage (backlog D1 / build.mdc §3.1): GuardDuty + Security Hub, the
always-on detective layer that feeds findings back to code. Optionally subscribes the CIS
benchmark via `cis_standards_arn`.

## Compliance
- SOC 2 — CC7.2, CC7.3; ISO 27001 — A.12; NIST 800-53 — SI-4, CA-7; CIS — 3.x (Security Hub)

## Inputs
- `org`, `env`
- optional: `cis_standards_arn`