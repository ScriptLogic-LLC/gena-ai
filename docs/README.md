# gena-ai — Multi-Cloud Controls-as-Code

This repository implements a **Controls-as-Code engine on Terraform + Terragrunt**.
Terraform HCL is the *policy language* and Terragrunt is the *scoping + enforcement*
layer. It delivers every benefit of **OPA/Rego** — declarative policy, one language,
deny-by-default, determinism, policy-as-code, testability, auditability, and separation
of policy from data — expressed in HCL rather than Rego.

The engine governs **eleven cloud surfaces** (and one SCM/CI surface, GitHub) around this architecture: *intent in, a plan you can trust out*.

| # | Surface | Provider (source) | Notes |
|---|---|---|---|
| 1 | AWS | `hashicorp/aws` | OIDC → STS |
| 2 | AWS GovCloud (US) | `hashicorp/aws` | partition `aws-us-gov` |
| 3 | Google Cloud | `hashicorp/google` + `google-beta` | Workload Identity Federation |
| 4 | Azure | `hashicorp/azurerm` | Managed Identity / federated creds |
| 5 | Azure Government | `azurerm` (`environment = "usgovernment"`) | `*.usgovcloudapi.net` |
| 6 | Oracle Cloud (OCI) | `oracle/oci` | compartments + policies |
| 7 | Oracle GovCloud | `oracle/oci` | gov realm |
| 8 | Alibaba Cloud | `aliyun/alicloud` | RAM + Resource Directory |
| 9 | Tencent Cloud | `tencentcloudstack/tencentcloud` | CAM + Organization |
| 10 | Cloudflare | `cloudflare/cloudflare` | Zero Trust / edge |
| 11 | Bunny.net | `BunnyWay/bunnynet` | edge rules |
| 12 | Kubernetes (workload surface) | `hashicorp/kubernetes` | RBAC guardrails |
| — | GitHub (SCM surface, not a cloud) | `integrations/github` | repo guardrails — validated |

The controlling specification lives in [`.cline/rules/build.mdc`](../.cline/rules/build.mdc); the runnable implementation lives under [`infra/`](../infra).

### Architecture at a glance

```mermaid
flowchart LR
    INTENT["Intent<br/>(.tfvars / Terragrunt inputs)"] --> ROOT["infra/root.hcl<br/>locals.clouds · mandatory_tags<br/>TG_CI_PROVIDER · hooks"]
    ROOT --> MODULES["infra/modules/&lt;cloud&gt;/&lt;name&gt;<br/>34 validated modules<br/>(policy = HCL)"]
    ROOT --> LEAVES["infra/envs/&lt;env&gt;/&lt;cloud&gt;/&lt;control&gt;/<br/>infra/accounts/**<br/>(41 leafs — scope)"]
    ROOT --> POLICY["infra/policy-library/&lt;cloud&gt;/<br/>deny/allow JSON (data)"]
    MODULES --> LEAVES
    LEAVES -->|"terragrunt plan<br/>-out=tfplan.binary"| GATE{"Deterministic gate<br/>SHA-256 checksum"}
    GATE -->|"approved plan only"| CLOUDS["11 cloud surfaces + GitHub SCM<br/>AWS · GovCloud · GCP · Azure · Azure Gov<br/>OCI · OCI Gov · Alibaba · Tencent<br/>Cloudflare · Bunny · Kubernetes"]
    HOOKS[".cline/hooks/<br/>PreToolUse.sh (allowlist)<br/>PostToolUse.sh (JSONL audit)"] -.->|"allow / DENY before provider"| GATE
    CLI["cmd/gena (gena CLI)<br/>modules · leafs list/status<br/>enable/disable"] -.->|"discovers + toggles"| MODULES
    CLI -.->|"renames terragrunt.hcl(.disabled)"| LEAVES
    TESTS["tests/ contract suite<br/>+ judges (tflint/Checkov …)"] -.->|"gates every module"| MODULES
```

---

## 1. The idea — OPA/Rego benefits, expressed in HCL

| OPA / Rego concept | Terraform / Terragrunt equivalent |
| --- | --- |
| `deny` rules (fail-closed) | SCP · GCP IAM-Deny / Org Policy · Azure Policy `deny` · OCI policy · RAM · CAM · Cloudflare Access deny + page rules |
| `allow` rules (least privilege) | IAM allow policies · role bindings · access rules |
| `default deny` root | remove root `FullAWSAccess` SCP · deny-* baseline first · fail-closed SG default |
| `input` / `data.json` | `.tfvars` · Terragrunt `inputs` · Terraform `data` sources (the GitHub leaf also reads `TG_GITHUB_REPOS`) |
| policy-vs-data separation | modules hold policy · `tfvars`/`inputs`/`policy-library/` hold data |
| `opa test` / `conftest test` | `terraform validate` + the `tests/` contract suite · per-module `terraform test` fixtures (§10) · `conftest verify` on the Rego policies · `tflint` / Checkov / Conftest as CI judges (`judges.md`) |
| `opa eval` (REPL) | `terraform console` / `plan -target` / `state pull` |
| schema validation | variable `type` + `validation {}` · `precondition` / `postcondition` |
| bundle / OCI registry | versioned modules + committed `.terraform.lock.hcl` (validated modules only) |
| decision logs | plan artifacts + Git history + native cloud audit trails |

A **control** is any cloud-native authorization/governance object codified in HCL. The ground rule (from `.cline/rules/build.mdc`): *if a control cannot be expressed as a declarative HCL resource with a reviewed plan, it is not a control.*

---

## 2. Operating principles embedded

1. **Three actors, no overlap of privilege** — planner (read-only) · reviewer (human, no write creds) · runner (JIT write creds, executes only the approved plan).
2. **Read-default, writes just-in-time** — standing read identity; a separate write identity is minted per approved plan and expires at run end.
3. **The deterministic gate** — `terraform plan -out=tfplan.binary` → SHA-256 → `terraform apply tfplan.binary` (nothing added at run time).
4. **Permission kernel (allowlist)** — a hook refuses anything outside the allowlist before it reaches a provider.
5. **Test before review (four judges)** — impact (`plan`) · security (Checkov, `tflint` and Conftest — all GATING) · cost (`infracost` — documented-skip until a credentialed read-only estimate env exists) · compliance (SOC 2 / CIS). Beneath the judges, every module's own rules are proven by `terraform test` (§10).
6. **Audit every step** — who asked, who approved, what ran, linked to the plan.
7. **Harness, not just code** — memory · ontology · skills · prompts · tools.
8. **BYOC data plane** — state, plan artifacts, lock tables, and KMS all live inside the governed boundary.
9. **Drift → back in code** — hand-made cloud changes are reconciled to HCL or flagged, never silently accepted.
10. **Close the control with evidence** — every control maps to SOC 2 / ISO 27001 / HIPAA / GDPR / NIST 800-53 / CIS / FedRAMP and attaches its assignment + plan + audit log.

## 3. Repository layout

```
.
├── .cline/
│   ├── rules/build.mdc              # Controls-as-Code spec (the source of truth)
│   └── hooks/
│       ├── PreToolUse.sh            # permission kernel (allowlist + destructive-verb block)
│       └── PostToolUse.sh           # JSONL audit trail
├── .github/workflows/               # GitHub side: controls-plan-apply.yml + drift-scan.yml
│   (gated by vars.TG_CI_PROVIDER — see "CI entry points" below)
├── .gitlab/ci/                      # GitLab side: plan-apply.yml + drift-scan.yml + defaults.yml
│   (mirrors the GitHub workflows; gated by $TG_CI_PROVIDER — same section)
├── cmd/gena/                        # gena CLI (module/leaf registry) — see docs/cli.md
├── docs/
│   ├── README.md                    # this file
│   ├── cli.md                       # gena CLI reference
│   └── backlog.md                   # control research → module roadmap
└── infra/                           # the runnable platform
    ├── root.hcl                     # org conventions · per-cloud variables (incl. TG_CI_PROVIDER) ·
    │                                 mandatory tags · permission-kernel + plan-checksum hooks
    ├── env.example                  # every TG_* variable documented (copy → source)
    ├── modules/<cloud>/<control>/   # the policy library (reusable, versioned controls)
    ├── policy-library/<cloud>/      # deny/allow policy JSON (data, kept apart from HCL)
    ├── envs/<env>/<cloud>/<control>/terragrunt.hcl   # leaf configs — one control per env/cloud
    ├── accounts/<cloud>/<account-id>/terragrunt.hcl  # boundary bootstrap (identity + state)
    └── tests → ../../tests/          # bash module suite (see §7) — lives at repo root
```

### Modules — the policy library

| Control | Module | Status |
| --- | --- | --- |
| SCP deny baseline | `modules/aws/scp-deny-baseline` | ✅ validated |
| S3 public-access block + Config rule | `modules/aws/s3-public-access` | ✅ validated |
| OIDC read/elevated-write identity split (thumbprint optional — AWS retrieves it since 2024-07) | `modules/aws/identity-oidc` | ✅ validated |
| IAM permissions-boundary ceiling | `modules/aws/permissions-boundary` | ✅ validated |
| Org-trail audit logging | `modules/aws/cloudtrail-org` | ✅ validated |
| Threat-detection coverage (GuardDuty + Security Hub) | `modules/aws/securityhub-baseline` | ✅ validated |
| Monthly budget + anomaly detection | `modules/aws/finops-budget` | ✅ validated (C3, C4) |
| ASG off-hours scheduler | `modules/aws/resource-scheduler` | ✅ validated (C3) |
| MFA enforcement (deny-without-MFA SCP + password policy) | `modules/aws/mfa-baseline` | ✅ validated |
| Immutable/WORM S3 storage (object lock) | `modules/aws/s3-object-lock` | ✅ validated |
| Backup with vault lock (WORM vault + plan) | `modules/aws/backup-baseline` | ✅ validated |
| RDS encryption + hardening | `modules/aws/rds-guardrails` | ✅ validated |
| Stale access removal (Access Analyzer + user inventory) | `modules/aws/iam-access-review` | ✅ validated |
| Cloud alarm baselines | `modules/aws/alarms-baseline` | ✅ validated |
| Org Policy + IAM Deny | `modules/gcp/org-policy-baseline` | ✅ validated |
| GCP billing budget | `modules/gcp/billing-budget` | ✅ validated (C3, C4) |
| Keyless WIF identity (read/write split) | `modules/gcp/wif-identity` | ✅ validated |
| GCP alert policies | `modules/gcp/alert-policies` | ✅ validated |
| Azure Policy deny + assignment | `modules/azure/policy-baseline` | ✅ validated |
| Azure subscription budget | `modules/azure/cost-budget` | ✅ validated (C3, C4) |
| Azure RBAC identity (Reader + federated) | `modules/azure/rbac-identity` | ✅ validated |
| CIS/SOC 2 initiative + evidence export | `modules/azure/cis-initiative` | ✅ validated |
| Azure Monitor alerts | `modules/azure/monitor-alerts` | ✅ validated |
| Compartment + identity-policy deny | `modules/oci/identity-baseline` | ✅ validated |
| Keyless read/write identity split | `modules/oci/identity-dynamic-group` | ✅ validated |
| Tenancy monthly budget | `modules/oci/budget` | ✅ validated (C3, C4) |
| Cloud Guard detective baseline | `modules/oci/cloud-guard-baseline` | ✅ validated |
| OCI monitor alerts | `modules/oci/monitor-alerts` | ✅ validated |
| Edge security (TLS + lockdown) | `modules/cloudflare/access-baseline` | ✅ validated |
| Branch protection + secret scanning | `modules/github/repo-guardrails` | ✅ validated |
| Kubernetes RBAC guardrails | `modules/kubernetes/rbac-guardrails` | ✅ validated |
| RAM deny baseline | `modules/alicloud/ram-baseline` | ✅ validated |
| CAM deny baseline | `modules/tencentcloud/cam-baseline` | ✅ validated |
| Pull-zone controls | `modules/bunny/pullzone-controls` | ✅ validated |

### Environments — leaf configs (41)

`infra/envs/<env>/<cloud>/<control>/terragrunt.hcl` — one per (environment, cloud, control):

- **dev**: `aws` (scp-baseline, s3-public-access, identity-oidc, permissions-boundary, finops-budget, resource-scheduler, securityhub-baseline, mfa-baseline, s3-object-lock, backup-baseline, rds-guardrails, iam-access-review, alarms-baseline), `gcp` (org-policy-baseline, billing-budget, wif-identity, alert-policies), `azure` (policy-baseline, cost-budget, rbac-identity, cis-initiative, monitor-alerts), `oci` (identity-baseline, identity-dynamic-group, budget, cloud-guard-baseline, monitor-alerts), `kubernetes` (rbac-guardrails), `alibaba`, `tencent`, `cloudflare`, `bunny`, `github` (repo-guardrails)
- **prod**: `aws` (cloudtrail-org), `aws-gov`, `azure-gov`, `oci-gov` (identity-baseline, identity-dynamic-group, budget, cloud-guard-baseline)
- **accounts**: `aws/111122223333` (identity bootstrap example)

### CI entry points (provider-selected)

One selector picks the whole CI side — GitHub Actions (default) or GitLab CI. The table and rules live under “Enforcement pipeline” below.

### Enforcement pipeline

- **CI providers (select one): `TG_CI_PROVIDER`** (`infra/env.example`; also readable in CI as a variable). Default `auto` runs **GitHub Actions**; `gitlab` runs the GitLab mirrors instead; **anything else disables both sides (fail closed)**. Values are lowercase and exact. Only one side ever executes a given control change.

| Provider | Selector | Plan + apply | Drift |
| --- | --- | --- | --- |
| GitHub Actions (default) | unset / `auto` / `github` | `.github/workflows/controls-plan-apply.yml` | `.github/workflows/drift-scan.yml` |
| GitLab CI | `gitlab` | `.gitlab/ci/plan-apply.yml` | `.gitlab/ci/drift-scan.yml` |
| neither | (anything else) | — all jobs skip / `never` | — |

```mermaid
flowchart TD
    PR["Pull request / push to main<br/>or schedule (drift)"] --> SEL{"TG_CI_PROVIDER<br/>unset / auto / github ?"}
    SEL -->|yes| GH["GitHub Actions<br/>.github/workflows/<br/>controls-plan-apply · drift-scan"]
    SEL -->|gitlab| GL["GitLab CI<br/>.gitlab/ci/<br/>plan-apply · drift-scan · defaults"]
    SEL -->|anything else| NONE["Both sides skip / never<br/>(fail closed — nothing hides)"]
    GH --> STAGE1["Stage 1 · triage-readonly<br/>validate + judges + plan<br/>-out=tfplan.binary + SHA-256"]
    GL --> STAGE1
    STAGE1 --> HP["Human reviewer approves<br/>exact plan checksum"]
    HP --> STAGE2["Stage 2 · production-infra<br/>JIT write identity (OIDC/WIF)<br/>apply tfplan.binary only<br/>+ PostToolUse JSONL audit"]
    STAGE2 --> DRIFT["Drift loop: hourly<br/>plan -detailed-exitcode -refresh-only<br/>→ reconcile to code or revert"]
```

The GitLab pipelines share install/install-check templates in `.gitlab/ci/defaults.yml`. Set `TG_CI_PROVIDER=gitlab` as a CI/CD variable in the GitLab project (group-level works too) plus a masked `TG_GITLAB_API_TOKEN` if you want the plan-digest MR comment; GitHub reads the optional repo-level variable of the same name (`vars.TG_CI_PROVIDER`). GitHub maps the two stages to jobs with an `upload-artifact`/`download-artifact` handoff; GitLab carries the locked plan across `needs:` in both directions — same locked-plan guarantee.
- `.cline/hooks/PreToolUse.sh` — blocks `destroy` / `import` / `force-unlock` / credential-exfil / metadata access, and gates `apply` behind a saved plan + `CONTROL_ALLOW_APPLY=1`.
- `.cline/hooks/PostToolUse.sh` — appends a JSONL record (who / when / what / plan / git-sha; reads `GITHUB_SHA` or `CI_COMMIT_SHA`) per tool call.
## 4. Per-cloud configuration (single, user-editable source)

All cloud access — **region**, account/subscription/tenancy/zone identifiers, and sovereign partition/realm/endpoints — is defined once in `infra/root.hcl` under `locals.clouds`, and read in leaves via `local.common.clouds[local.cloud]`. Every value is an environment variable with a documented default (see `infra/env.example`).

```bash
cp infra/env.example infra/.env && source infra/.env
export TG_AWS_REGION=eu-west-1          # per-run override, e.g.
```

| Cloud | region | identity | sovereign |
| --- | --- | --- | --- |
| AWS / AWS Gov | `TG_AWS[_GOV]_REGION` | `account_id`, `profile` | `partition` `aws` / `aws-us-gov` |
| GCP | `TG_GCP_REGION` | `org_id`, `project_id`, `billing_account` | Assured Workloads |
| Azure / Azure Gov | `TG_AZURE[_GOV]_REGION` | `subscription_id`, `management_group_id` | `environment` `public`/`usgovernment`, `metadata_host` |
| OCI / OCI Gov | `TG_OCI[_GOV]_REGION` | `tenancy_ocid`, `user_ocid`, `fingerprint`, `private_key_path` | `realm` `oraclecloud.com` / `oraclegovcloud.com` |
| Alibaba / Tencent | `TG_ALICLOUD_REGION` / `TG_TENCENT_REGION` | `uid` / `uin`, `endpoint` | — |
| Cloudflare / Bunny | (global) | `account_id`/`zone_id` / `storage_region` | — |
| GitHub (SCM surface) | — | `org`, `repo` from `TG_GITHUB_ORG` / `TG_GITHUB_REPO`; repos list from `TG_GITHUB_REPOS` | `GITHUB_TOKEN` env (never committed) |

Secrets never appear in these files — each provider consumes its own native env vars (`AWS_*`, `GOOGLE_APPLICATION_CREDENTIALS`, `ARM_*`, `OCI_*`, `ALICLOUD_*`, `TENCENTCLOUD_*`, `CLOUDFLARE_API_TOKEN`, `BUNNYNET_API_KEY`).

A leaf consumes it as:

```hcl
include "root" { path = find_in_parent_folders("root.hcl") }

locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "aws"
  cfg    = local.common.clouds[local.cloud]
}

generate "provider" {
  contents = <<-EOT
    provider "aws" {
      region = "${local.cfg.region}"
    }
  EOT
}
# … remote_state {}, terraform { source }, and inputs use local.cfg.* / local.common.*
```

## 5. Quick start

```bash
# 1. Configure per-cloud variables (see infra/env.example)
cp infra/env.example infra/.env && source infra/.env

# 2. Validate the Terragrunt config stack (no cloud creds needed)
cd infra
terragrunt hclfmt --check

# 3. Validate a module (syntax + provider schema)
cd modules/aws/scp-deny-baseline
terraform init -backend=false
terraform validate

# 4. Check a leaf's inputs line up with its module
cd ../../../envs/dev/aws/scp-baseline
terragrunt validate-inputs

# 5. Dry-run the permission kernel (from repo root)
cd ../../../../..
bash .cline/hooks/PreToolUse.sh terraform destroy                     # DENY
CONTROL_ALLOW_APPLY=1 bash .cline/hooks/PreToolUse.sh terraform apply tfplan.binary  # ALLOW

# 6. Plan → review → locked apply (requires real cloud creds + state backend)
cd infra/envs/dev/aws/scp-baseline
terragrunt plan -out=tfplan.binary
CONTROL_ALLOW_APPLY=1 terragrunt apply tfplan.binary
```
## 6. Validation status

| Check | Result |
| --- | --- |
| `terraform fmt --check` (all modules) | ✅ clean |
| `terraform validate` (aws ×14, gcp ×4, azure ×5, oci ×5, alicloud, tencentcloud, bunny, cloudflare, github, kubernetes — all 34 modules) | ✅ all pass |
| `Checkov` security gate (pinned image, 8 intentional skips w/ reasons, 1 fixed in code) | ✅ 44 passed / 0 failed, exit 0 (BASELINED 2026-11-26) |
| `Infracost` cost judge | ⏸️ documented-skip (needs credentialed read-only estimate env) |
| `terragrunt hclfmt --check` (all configs) | ✅ clean |
| `terragrunt validate-inputs` (all leaves, 41/41) | ✅ all pass |
| `tests/` (contract suite + per-module `terraform test`, §10) | ✅ 34/34 modules pass; the exact run count is printed by `bash tests/run_all.sh` |
| `conftest verify` (Rego policy unit tests) | ✅ 14/14 |
| Permission-kernel & audit hook behavior | ✅ tested (destroy / planless-apply blocked; saved-plan apply allowed) |

Two provider-schema details were learned the hard way and are now pinned in the build:
GCP `google_org_policy_policy` list constraints use `spec.rules.values.allowed_values` (not `allow {}`), and Azure `azurerm_policy_definition` does not accept `tags`.
(`aws_ce_anomaly_subscription` likewise needs `name` + `monitor_arn_list` + `frequency`, not a bare `monitor_arn`.)

### Not yet exercised

- No live `terraform apply` / `plan` against real clouds (requires credentials + a remote state backend).
- Static-analysis and cost judges: **Checkov GATES both pipelines** (pinned `bridgecrew/checkov@sha256:68da…`, `--config-file`, no soft-fail; 8 intentional skips with written reasons in `.checkov.yml`). `tflint` is also a gating judge in both CIs (same `TG_JUDGE_TFLINT` posture). Infracost remains documented-skipped until a credentialed-but-read-only estimate environment exists.

## 7. Provider pinning (all modules validated)

All 34 modules pin a provider `source` + `version` and ship a committed `.terraform.lock.hcl`
(build.mdc §7.3). The former reference-only trio was promoted this pass: `alicloud/ram-baseline`
(`aliyun/alicloud` `~> 1.0` → 1.294.0), `tencentcloud/cam-baseline` (`tencentcloudstack/tencentcloud`
`~> 1.0` → 1.83.46), and `bunny/pullzone-controls` (`BunnyWay/bunnynet` `~> 0.20` → 0.20.3 — the
registry has no `BunnyWay/terraform-provider-bunny`; the canonical source is `BunnyWay/bunnynet`).

## 8. Next steps

1. ✅ Pin + validate the **Bunny provider source** — resolved to `BunnyWay/bunnynet` `~> 0.20` (the registry carries no `BunnyWay/*` under the old repo name) — and the **Alibaba / Tencent versions** (`aliyun/alicloud` `~> 1.0`, `tencentcloudstack/tencentcloud` `~> 1.0`). Lockfiles committed, `init`/`validate` clean; all 34 modules are now validated.
2. ✅ Add `remote_state` backends for the **OCI**, **Cloudflare**, and **Bunny** leaves — OCI uses an S3-compatible Object Storage backend (`s3`), Cloudflare/Bunny use `gcs` (global edge, no region). Provision the buckets + per-cloud credentials before `plan`/`apply` (the backend config itself is scaffolded).
3. ~~Wire the planned `plan`-stage judges~~ — ✅ Checkov gates both CIs (pinned image, `--config-file`, no soft-fail; 8 intentional skips + 1 code fix, `reports/` SARIF+console artifacts). Remaining: credentialed read-only estimate env for Infracost, then `.checkov.baseline` calibration is *replaced by* the in-file skip registry — new findings block merge unless added with a reason.
4. `git init` and commit.
5. Point leaves at tagged git refs (`terraform { source = "git::…?ref=vX.Y.Z" }`) instead of local module paths.

---

## 8.1. C3 — right-size + ownership tagging (FinOps closure)

| Item | Where | What landed |
|---|---|---|
| `required_tags` formalized | `infra/modules/aws/finops-budget`, `aws/resource-scheduler`, `gcp/billing-budget`, `azure/cost-budget`, `oci/budget` | `list(string)` allow-listed to the four root mandatory tags (`owner`, `cost-center`, `data-classification`, `compliance`) |
| Fail-closed tags | same modules | `missing_cost_tags_rejected` / `partial_cost_tags_rejected` runs in each module's `tests/*.tftest.hcl` (`expect_failures`) — planning fails unless every `required_tags` key is present in `mandatory_tags`/`mandatory_labels`/`freeform_tags` |
| Provider tag truth | same modules | AWS budget (`aws_budgets_budget` `tags`), OCI (`oci_budget_budget` `freeform_tags`) are native; GCP `google_billing_budget` + Azure consumption budgets expose no resource tags/labels, so a validated evidence output (`cost_allocation_labels` / `cost_allocation_tags`) carries the ownership model — same honesty as root two-hat and `aws_budgets_budget_action` tradeoffs |
| Leaves wired to root | `infra/envs/dev/aws/finops-budget`, `aws/resource-scheduler`, `gcp/billing-budget`, `azure/cost-budget`, `oci/budget` | `mandatory_tags = local.common.mandatory_tags` / `mandatory_labels = local.common.mandatory_tags` (GCP) / `freeform_tags = local.common.mandatory_tags` (OCI); Azure leaf also sets `alert_email_addresses` via `TG_AZURE_BUDGET_ALERT_EMAILS` |

No new provider families — pure AWS/Azure/GCP/OCI extension of the existing FinOps (C1/C2).

Remaining backlog beyond C3/C4: F2/F3 (PagerDuty, Datadog), D2 (Wiz/Snyk packaging), G3 (Backblaze/Neon), H1 (AI governance), §8.5 git-ref pinning and §8.6 national-sovereign leaves.

## 8.2. C4 — cost-center enforcement (`allow_unattributed` guard)

Same 4 budget modules as C3 (`aws/finops-budget`, `gcp/billing-budget`, `azure/cost-budget`, `oci/budget`).

| Item | What landed |
|---|---|
| `allow_unattributed` (bool, default `false`) | `false` = budget + (AWS) `aws_ce_cost_allocation_tag` resources are created (`count = 0/1`); `true` = budget resources are count-gated off and `budget_id`/`budget_name` emit `null` so unattributed spend is detectable. Required-tags contract stays enforced either way — the flag guards *budget existence*, not tag presence. |
| AWS CE attribution | `aws_ce_cost_allocation_tag` `tag_key`s are now **verbatim hyphenated** (`cost-center`, `data-classification`) to match the resource tags — the prior underscored form would never attribute spend in Cost Explorer. `cost_allocation_tag_keys` output now returns `var.required_tags` verbatim. |
| Partial-tag fixtures | `partial-cost-tags` / `partial-cost-labels` added for all 4 modules: a single tag (`owner`) must also fail — the full 4-tag allow-list is the contract, not a non-empty map. |
| Provider honesty | GCP `google_billing_budget` has no resource labels/tags argument — labels are module-boundary + evidence output only. Azure consumption budgets expose no tags/labels either. OCI `defined_tags` are **not** created by this module (namespace must pre-exist in the tenancy) — do not claim defined-tags enforcement. |


## 9. Operating model → this-repo mapping

| Operating concept | Lands here |
| --- | --- |
| Intent in / deterministic plan out | `root.hcl` hooks + CI plan checksum |
| Planner vs reviewer vs runner | `modules/aws/identity-oidc` read/elevated-write split |
| Read-only by default | Stage 1 `triage-readonly` (elevated role only on explicit opt-in) |
| JIT write, scoped + expiring | OIDC / WIF / federated write identities (`max_session_duration` bound) |
| Human approves exact commands | required-reviewer `production-infra` environment (GitHub) / manual protected env (GitLab) |
| Permission kernel (allowlist) | `.cline/hooks/PreToolUse.sh` + `before_hook` (`destroy`/`import`/planless-`apply` denied) |
| Sandbox isolation | CI runner isolation (read-only, no standing creds) |
| Memory / ontology / skills | `.cline/rules/build.mdc` + module library |
| Drift → back in code | post-apply `plan -detailed-exitcode` check + hourly `drift-scan` pipelines |
| SOC 2 closure with evidence | per-module README compliance mappings; [backlog](backlog.md) tracks the evidence tier (D/E/F/G) still to build |

---

*Intent-in / deterministic-plan-out architecture, implemented with Cline MDC rules, Terraform, Terragrunt, and GitHub Actions — with GitLab CI mirrors selected via `TG_CI_PROVIDER`.*

## 10. Test suite (`tests/` + per-module `tests/*.tftest.hcl`)

Testing is two layers, run together by one entrypoint (`bash tests/run_all.sh`):

| Layer | What it proves | Where |
| --- | --- | --- |
| **Structural contract** (bash) | Every module is formatted, validates, pins its provider, commits a lockfile, types and describes every variable, and carries guards | `tests/module/<cloud>-<name>.sh` → `tests/lib/run_module.sh` |
| **Behavioural** (`terraform test`) | The module's own rules actually fire: hostile inputs are rejected (`expect_failures`), safe defaults hold, opt-in hats stay off, self-guards trip | `infra/modules/<cloud>/<name>/tests/*.tftest.hcl` |

The behavioural layer uses `mock_provider` and `command = plan`, so it needs **no cloud
credentials and no network access to any cloud**. Every module ships one; the suite
prints the live inventory on its last lines (see "Running the suite").

> **Why `terraform test` and not inline fixtures.** An earlier scheme generated tiny
> `module "u" { a = 1 b = 2 }` roots and counted *any* `init`/`validate` failure as
> "rejected". Terraform rejects that single-line form as a **syntax error**, so all 40
> fixtures "passed" without ever reaching the module, and `validate` cannot evaluate
> `precondition` rules anyway (those run at plan). They were removed; the same hostile
> inputs now live in `.tftest.hcl` files where they exercise the real rule.

### Structural gates (per module)

`tests/lib/run_module.sh <cloud> <name>` runs, in order:
1. Canonical files exist (`main.tf`, `variables.tf`, `versions.tf`, `README.md`).
2. `terraform fmt -check -diff`.
3. `terraform init -input=false -backend=false` + `terraform validate -no-color`
   (reference-only modules assert their `versions.tf` marker and skip `init`).
4. Provider `source` + `version` pinned (reference-only asserts the unpinned marker).
5. Committed `.terraform.lock.hcl` wherever a version is pinned.
6. Every variable has a `type` and `description`; `env` carries a `validation {}`.
7. Guards present: `validation`, `precondition`, `postcondition` or `lifecycle`.
8. README cites the spec or a compliance framework.
9. Two-hat identity convention (identity modules only): an off-by-default elevated flag
   plus read **and** write outputs.
10. Runs the module's `terraform test` fixtures; a module that declares rules but ships no
    `tests/*.tftest.hcl` is reported as `INFO ... untested rules`.

### Behavioural tests (`terraform test`)

Run one module, or all of them without the structural gates:

```bash
# one module
cd infra/modules/aws/identity-oidc && terraform init -backend=false && terraform test

# every module that ships tests, with a shared provider cache
bash tests/run_tftests.sh
bash tests/run_tftests.sh aws/rds-guardrails gcp/alert-policies   # a subset
```

What a fixture looks like. This one proves the elevated write role rejects broad managed
policies, and it caught a real bug: the guard's regex never matched `…:policy/AdministratorAccess`.

```hcl
mock_provider "aws" {
  mock_data "aws_partition" { defaults = { partition = "aws" } }
}

variables {
  org         = "acme"
  env         = "dev"
  github_org  = "acme"
  github_repo = "infra"
}

run "admin_policy_on_write_hat_rejected" {
  command = plan
  variables {
    enable_elevated_role = true
    write_policy_arns    = ["arn:aws:iam::aws:policy/AdministratorAccess"]
  }
  expect_failures = [var.write_policy_arns]
}
```

Conventions every fixture follows: one `run` per behaviour; a happy-path run that asserts
defaults; one run per validation or precondition (`expect_failures` names the exact
variable or resource); matching *and* mismatching self-guard runs; and a pinned mock value
wherever a provider validates a computed string (partitions, resource IDs).

### Running the suite

```bash
# Everything (structural gates + terraform test), from the repo root
bash tests/run_all.sh
```

The last lines are generated from the filesystem, never typed by hand:

```text
inventory: <modules> modules · <leafs> leafs · <files> terraform-test files (<runs> runs)
=== contract suite: <passed> passed, <failed> failed ===
```

`bash tests/docs_counts.sh` prints those numbers on their own, and
`bash tests/docs_counts.sh --check` fails if any `docs/*.md` still states a different module
or leaf count (it ignores numbers below 10, which are subsets such as "the 4 FinOps
modules"). The suite sets `TF_PLUGIN_CACHE_DIR=$HOME/.terraform.d/plugin-cache` so every
module shares one provider download instead of each fetching ~650 MB.

### Other test layers

| Layer | Command | Gate? |
| --- | --- | --- |
| Go CLI (`gena`) | `go test ./...` | gating (CI) |
| Permission kernel (`PreToolUse.sh`) | `bash tests/hooks/pre_tool_use_test.sh` | gating (CI) |
| Audit trail (`PostToolUse.sh`) | `bash tests/hooks/post_tool_use_test.sh` | gating (CI) |
| Rego policy unit tests | `conftest verify --policy infra/.conftest/policies` | gating (CI) |
| Terratest (real AWS dev account) | `cd test/terratest && go test -v ./...` | advisory, needs credentials |

### Feedback loop

```mermaid
flowchart LR
    RUN["bash tests/run_all.sh"] --> S{"Structural gates<br/>fmt · validate · pin · lockfile<br/>vars · guards"}
    S -->|PASS| B{"terraform test<br/>mock_provider · plan-only<br/>expect_failures"}
    S -->|FAIL| FIX
    B -->|PASS| OK["Regression guard<br/>for future changes"]
    B -->|FAIL| FIX["Fix the module<br/>(the rule, not the test)"]
    FIX --> RUN
```

When a check fails:
1. Read the failing `run "<name>"` (or the `FAIL:` line); it names the exact rule.
2. Decide whether the **module** or the **test** is wrong. Several real defects were found
   this way (a guard regex that never matched, a default that crashed `plan`, a name over a
   provider's length limit). Do not loosen an assertion just to make it pass.
3. Re-run just that module (`bash tests/run_tftests.sh <cloud>/<name>`), then the whole suite.
4. CI runs the same entrypoint, so a module that breaks locally cannot merge.

### Adding a module to the suite
1. Create `tests/module/<cloud>-<name>.sh` (a `#!/usr/bin/env bash` wrapper that
   `exec`es `"$(dirname "${BASH_SOURCE[0]}")/../lib/run_module.sh" "<cloud>" "<name>"`).
2. Add `infra/modules/<cloud>/<name>/tests/<name>.tftest.hcl` following the conventions above.
3. `tests/run_all.sh` auto-sweeps `tests/module/*.sh`, so there is no manual registration.

To add a structural check for every module, extend `tests/lib/run_module.sh`.

### What is covered (and what is not)

Every module is version-pinned, validated, and has behavioural tests (inventory:
`bash tests/docs_counts.sh`). Judges run at plan stage on both CIs: **tflint, Checkov
and Conftest gate**; Trivy, Semgrep, TruffleHog and Terratest are advisory and off by
default; Infracost documents its skip until a credentialed read-only estimate
environment exists (see `infracost.yml`, `judges.md`).

What `terraform test` **cannot** tell you: it runs against `mock_provider`, so it proves
the module's own rules and the provider's *schema-level* validation (it caught a name
over Azure's 24-character limit), not how a real cloud API behaves. Terratest covers a
few AWS controls against a real dev account and is advisory.
| Module | Init | Validate | fmt | Outputs | Vars | Resources |
|--------|------|----------|-----|---------|------|-----------|
| identity-oidc | ✅ | ✅ | ✅ | read/write ARNs, OIDC ARN | org/env/github/repo, opt-in elevated, boundary, session | roles + attachments |
| permissions-boundary | ✅ | ✅ | ✅ | boundary ARN/name/id | org/env, boundary_actions, tags | boundary policy + preconditions |
| cloudtrail-org | ✅ | ✅ | ✅ | trail/bucket/KMS outputs | org/env, trail/retention vars, tags | trail + KMS + bucket stack |
| finops-budget | ✅ | ✅ | ✅ | budget ID/name, anomaly ARN, `cost_allocation_tags`, `cost_allocation_tag_keys` | org/env, limits, SNS/emails, `required_tags` + `mandatory_tags`, `allow_unattributed` | budget + CE monitor/subscription + validated ownership tagging + CE cost-allocation (C4) |
| resource-scheduler | ✅ | ✅ | ✅ | — | org/env, ASG names, cron windows, `required_tags` + `mandatory_tags` | up/down scale schedules |
| scp-deny-baseline | ✅ | ✅ | ✅ | policy ID/ARN/document/targets | org/env, deny_actions, target_ids | SCP + attachments |
| s3-public-access | ✅ | ✅ | ✅ | block ID, config-rule ARN | org/env, tags | account block + Config rule |
| billing-budget | ✅ | ✅ | ✅ | budget ID/display name, `cost_allocation_labels` (null when `allow_unattributed`) | org/env, billing account, limits, `required_tags` + `mandatory_labels`, `allow_unattributed` | billing budget (labels on the evidence model — `google_billing_budget` takes no resource labels) |
| cost-budget | ✅ | ✅ | ✅ | budget ID/name, `cost_allocation_tags` (null when `allow_unattributed`) | org/env, subscription, dates/emails, `required_tags` + `mandatory_tags`, `allow_unattributed` | consumption budget |
| identity-baseline | ✅ | ✅ | ✅ | policy output | org/env, compartment/policy vars | compartment + identity policy |
| identity-dynamic-group | ✅ | ✅ | ✅ | read/write group+policy OCIDs | org/env, matching rules, opt-in elevated, scoped write | dynamic groups + least-privilege policies |
| budget (OCI) | ✅ | ✅ | ✅ | budget ID/name, `cost_allocation_tags` (null when `allow_unattributed`) | org/env, limit, alert %, emails, `required_tags` + `freeform_tags`, `allow_unattributed` | budget + forecast/actual alerts |
| cloud-guard-baseline | ✅ | ✅ | ✅ | config + target OCIDs | org/env, reporting region, recipes | Cloud Guard config + target |
| access-baseline | ✅ | ✅ | ✅ | policy outputs | org/env, zone/rule vars | access policy + ruleset |
| repo-guardrails | ✅ | ✅ | ✅ | repo + branch-protection outputs | `repositories`, branch/reviews, scanning flags | repo settings + `branch_protection_v3` |
| ram-baseline | ✅ | ✅ | ✅ | policy ID | org/env | RAM deny policy |
| cam-baseline | ✅ | ✅ | ✅ | policy ID | org/env | CAM deny policy |
| pullzone-controls | ✅ | ✅ | ✅ | pull zone ID | org/env, origin_url | pull zone + origin + routing |
| wif-identity | ✅ | ✅ | ✅ | pool + SA emails | org/env, project, github org/repo, roles | WIF pool/provider + SA + IAM |
| rbac-identity | ✅ | ✅ | ✅ | app/SP object IDs | org/env, subscription, github org/repo, roles | app + SP + fed cred + role assignments |
| rbac-guardrails | ✅ | ✅ | ✅ | SA/ClusterRole/NetPol names | org/env, namespace | ClusterRole/binding + SA + deny-all NetPol |
| securityhub-baseline | ✅ | ✅ | ✅ | GuardDuty/Security Hub IDs | org/env, CIS ARN | GuardDuty + Security Hub + standards sub |
| mfa-baseline | ✅ | ✅ | ✅ | MFA SCP policy ID | org/env, password policy | deny-without-MFA SCP + password policy |
| s3-object-lock | ✅ | ✅ | ✅ | bucket ID/ARN | org/env, bucket, retention | WORM bucket + versioning + public block |
| backup-baseline | ✅ | ✅ | ✅ | vault ID/ARN, plan ID | org/env, lock/retention/schedule | locked vault + daily backup plan |
| rds-guardrails | ✅ | ✅ | ✅ | RDS id/ARN/endpoint | org/env, engine/version/class, KMS, retention | encrypted RDS + no public access |
| cis-initiative | ✅ | ✅ | ✅ | initiative/assignment IDs | org/env, subscription, built-in CIS id | looks up the built-in CIS initiative (data source) + subscription assignment |
| iam-access-review | ✅ | ✅ | ✅ | analyzer ID/ARN, reviewed users | org/env, analyzer, users | Access Analyzer + IAM user inventory |
| alarms-baseline | ✅ | ✅ | ✅ | alarm ID/ARN | org/env, destination, metric, threshold | CloudWatch CPU alarm |
| alert-policies | ✅ | ✅ | ✅ | policy/channel IDs | org/env, project, email, metric | email channel + CPU alert policy |
| monitor-alerts | ✅ | ✅ | ✅ | action group/alert IDs | org/env, RG, target, email | action group + CPU metric alert |
| monitor-alerts (OCI) | ✅ | ✅ | ✅ | alarm ID | org/env, tenancy, metric compartment, destination | OCI CPU alarm |

Self-guarding (backlog I1) is a **pattern inside** the AWS/GCP/Azure modules, not a module of its
own: each accepts an optional `expected_account_id` / `expected_project_id` /
`expected_subscription_id` and refuses to plan against any other target through a
`terraform_data.guard` precondition. Every such module has a matching and a mismatching test run.
