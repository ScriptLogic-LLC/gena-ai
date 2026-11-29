# aws/mfa-baseline

MFA enforcement (backlog E1 / build.mdc §3.1): a deny-without-MFA SCP at the org level, plus
a strict IAM account password policy for any remaining static credentials.

## Compliance
- SOC 2 — CC6.1, CC6.2; ISO 27001 — A.9; NIST 800-53 — AC-2, IA-2; CIS AWS — 1.5 (MFA)

## Inputs
- `org`, `env`
- optional: `enable_password_policy`, `minimum_password_length`, `allow_users_to_change_password`,
  `max_password_age`, `password_reuse_prevention`