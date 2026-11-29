# gcp/org-policy-baseline

Org Policy + IAM Deny — the Rego-deny substitute for GCP (build.mdc §3.5). Enforces service-account key prohibition, shielded VMs, uniform bucket-level access, allowed identity domains, and an org-wide IAM Deny policy.

## Compliance
- SOC 2 — CC6.1, CC6.6; ISO 27001 — A.9; NIST 800-53 — AC-3, IA-5
- CIS GCP — 1.4 (SA keys), 5.1 (public buckets)

## Inputs
- `org`, `env`, `org_id`, `allowed_member_domains`, `denied_permissions`, `labels`
- Sovereign note: no separate Gov partition — use Assured Workloads + region org policies.
