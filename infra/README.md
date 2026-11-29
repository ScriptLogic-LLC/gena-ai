# infra — Multi-Cloud Controls-as-Code (Terraform + Terragrunt)

Realizes `.cline/rules/build.mdc`: Terraform HCL is the policy language, Terragrunt is the scoping + enforcement layer, giving every OPA/Rego benefit (declarative, deny-by-default, deterministic, testable, auditable, decoupled policy) without Rego.

## Layout

```
infra/
├── root.hcl                       # ROOT: conventions, per-cloud variables, mandatory tags, hooks
├── modules/<cloud>/<control>/     # the policy library (reusable, versioned controls)
├── policy-library/<cloud>/        # deny/allow policy JSON (DATA, kept apart from modules)
├── envs/<env>/<cloud>/<control>/  # leaf terragrunt.hcl = one control per env/cloud
└── accounts/<account-id>/         # boundary scaffolding (OIDC/WIF/federated identity bootstrap)
```

## Per-cloud configuration (user-editable, single source)

All cloud access — **region**, account/subscription/tenancy/zone identifiers, sovereign
partition/realm/endpoints, and CI selection — is defined ONCE in `root.hcl` under
`locals.clouds`, and read in leaves via `local.common.clouds[local.cloud]`. Override any
value with a `TG_<CLOUD>_<VAR>` environment variable (see `env.example`):

```bash
cp infra/env.example infra/.env && source infra/.env   # then: terragrunt plan
export TG_AWS_REGION=eu-west-1                          # per-run override
export TG_CI_PROVIDER=gitlab                            # switch CI side (default: GitHub)
```

| Cloud | region | identity | sovereign |
| --- | --- | --- | --- |
| AWS / AWS Gov | `TG_AWS[_GOV]_REGION` | account_id, profile | partition `aws`/`aws-us-gov` |
| GCP | `TG_GCP_REGION` | org_id, project_id, billing | (Assured Workloads) |
| Azure / Azure Gov | `TG_AZURE[_GOV]_REGION` | subscription_id, management_group_id | environment `public`/`usgovernment`, metadata_host |
| OCI / OCI Gov | `TG_OCI[_GOV]_REGION` | tenancy/user OCID, fingerprint, key | realm oraclecloud.com / oraclegovcloud.com |
| Alibaba | `TG_ALICLOUD_REGION` | uid, endpoint | — (⚠️ reference-only: version unpinned) |
| Tencent | `TG_TENCENT_REGION` | uin, endpoint | — (⚠️ reference-only: version unpinned) |
| Cloudflare / Bunny | (global) | account_id/zone_id / storage_region | edge — Bunny ⚠️ reference-only: version unpinned |

| GitHub (SCM surface) | — | `TG_GITHUB_ORG` / `TG_GITHUB_REPO` (+ `TG_GITHUB_REPOS` list) | `GITHUB_TOKEN` env (never committed) |

## How to add a control

Secrets are never in these files — each provider reads its own native env vars.

1. **Deny baseline first** (`modules/<cloud>/*-deny-baseline`) — never open a boundary without it.
2. Add a leaf `envs/<env>/<cloud>/<control>/terragrunt.hcl` that `include "root"`, declares its `remote_state` + `generate "provider"` (except the documented no-backend OCI/Cloudflare/Bunny leaves), and pins `terraform { source }`.
3. Run the judges: `terraform fmt -check`, `validate`, `plan`, then static analysis (`tflint` / Checkov — CI-side, not yet wired in).
4. Open a plan-only PR with the plan + SHA-256; a cloud engineer approves; Stage 2 applies the locked plan with a JIT write identity (GitHub artifact handoff or GitLab `needs:` — same guarantee both sides).

## Runbook (read-only triage → locked apply)

```bash
cd infra/envs/dev/aws/scp-baseline
terragrunt init          # read-only identity
terragrunt plan -out=tfplan.binary   # Stage 1: triage-readonly
# ... PR review + approval ...
CONTROL_ALLOW_APPLY=1 terragrunt apply tfplan.binary   # Stage 2: production-infra
```

## Convention quick reference

- **Naming** `<org>-<cloud>-<env>-<purpose>` (e.g. `acme-aws-prod-scp-deny`).
- **Mandatory tags** `owner`, `cost-center`, `data-classification`, `compliance` (set in root `locals.mandatory_tags`).
- **Sovereign qualifiers** `azg` (Azure Gov), `gc`/`awg` (AWS GovCloud), `ocig` (OCI Gov).
- **Identity split** `…-triagero` (read) vs `…-apply` (JIT elevated write, opt-in only) — never share an identity (§5.1).
- Providers for AWS/GCP/Azure are version-locked in each module's `versions.tf`; sovereign/edge providers use explicit `source` (see module READMEs).
