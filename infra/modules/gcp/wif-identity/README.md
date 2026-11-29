# gcp/wif-identity

Keyless GCP identity (build.mdc §3.5 / backlog A3). Workload Identity Federation maps GitHub
OIDC tokens to a standing read service account — no service-account keys. Read by default; the
elevated write hat is opt-in.

## Compliance
- SOC 2 — CC6.1, CC6.2; ISO 27001 — A.9; NIST 800-53 — AC-3, AC-6

## Inputs
- `org`, `env`, `project_id`, `github_org`, `github_repo`
- optional: `read_roles`, `enable_elevated_service_account`, `elevated_roles`