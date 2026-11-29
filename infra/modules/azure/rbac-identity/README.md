# azure/rbac-identity

Azure RBAC identity (backlog A4 / build.mdc §3.6). App registration + service principal using a
keyless GitHub OIDC federated credential — no client secret. Reader + Monitoring Reader read-only;
an opt-in elevated write SP (scoped role, `Owner` rejected) is created when enabled.

## Compliance
- SOC 2 — CC6.1, CC6.2; ISO 27001 — A.9; NIST 800-53 — AC-3, AC-6

## Inputs
- `org`, `env`, `subscription_id`, `github_org`, `github_repo`
- optional: `read_subject_pattern`, `write_subject_pattern`, `enable_elevated`, `elevated_role_name`