# Control Backlog — cloud control research

A prioritized list of **additional controls** to add to the multi-cloud Controls-as-Code
engine, each traced to its research source and mapped to a Terraform/Terragrunt module that
fits the existing `infra/` layout (root `root.hcl`, `modules/<cloud>/<name>`, leaves under
`envs/{dev,prod}`). Sources for each item are cited in the tables below.

> Ground rule reminder (`.cline/rules/build.mdc`): *if a control cannot be expressed as a
> declarative HCL resource with a reviewed plan, it is not a control.*

### Inspiration

> This backlog used [dave.io](https://dave.io) and its published
> [documentation](https://docs.dave.io) as a research source for control patterns and
> integration concepts. Implementation remains original to this repository and is based
> on the public, independently verifiable AWS/GCP/Azure/Kubernetes documentation and
> Terraform interfaces cited below.

---

## 1. Research method and sources

| Surface | Findings |
| --- | --- |
| **Website** | Product pages (`/how-it-works`, `/harness`, `/security`, `/byoc`, `/dave-mcp`, `/build-vs-buy`); 8 use-case pages (`cloud-cost`, `soc2-control-closure`, `drift-detection`, `security`, `shift-left`, `cloud-migration`, `sre-and-incidents`, `project-management`); `/integrations` (55 integrations); `/blog` |
| **Support docs** (`docs.dave.io`) | Full index at [`llms.txt`](https://docs.dave.io/llms.txt) + per-integration `.md` pages. The **AWS/Azure/GCP/Kubernetes pages publish the exact roles, policies, and Terraform module variables** [dave.io](https://dave.io) uses. |
| **Git repos** | GitHub org is **`daveio`** (docs config `gitSource { owner: "daveio", repo: "app" }`), but it has **0 public repos** — `app` is `isPrivate: true`. Artifacts ship as a private Helm chart (`ghcr.io/daveio/charts/agent`) and a release-bucket Terraform module (`dave-byoc-prod-templates.s3.amazonaws.com`), not source. |
| **White papers** | The `/blog` "practical guide" series (e.g. [*How a DevOps AI Agent Fits Into an Existing CI/CD Pipeline*](https://www.dave.io/blog/devops-ai-agent)) plus the SOC 2 / ISO 27001 / GDPR / HIPAA trust center. |

**Key invariant.** Every researched capability reduces to the same 5-step control shape:

1. **Read-only by default** (standing read identity, no secrets, `Viewer`/`Reader`/`ViewOnlyAccess`).
2. **Deterministic plan** (`terraform plan -out=tfplan.binary`).
3. **Human approval** before anything is applied.
4. **Time-scoped write** (a separate identity, minted for *this plan only*, expires at run end).
5. **Verify in the source tool** (re-scan, re-check bill, re-check plan).

The platform already encodes steps 2–4; the backlog below closes gaps in steps 1 and 5 and
adds the *domain-specific* controls.

---

## 2. What already survives mapping (incremental only)

| Existing module | Researched analogue |
| --- | --- |
| `aws/s3-public-access` | The documented fix for "S3 bucket `exports-prod` is public" (`aws_s3_bucket_public_access_block`). |
| `aws/scp-deny-baseline`, `gcp/org-policy-baseline`, `azure/policy-baseline` | Deny-by-default ceilings. |
| `aws/identity-oidc` | The AWS "two hats" pattern (assumed role, no keys, external ID). |

---

## 3. Backlog — additional controls by domain

> **Implemented this pass (see `infra/`):** A1 `aws/permissions-boundary` · A2 `aws/identity-oidc` elevated role (off by default) · A3 `gcp/wif-identity` · A4 `azure/rbac-identity` · A5 `kubernetes/rbac-guardrails` · A6 `github/repo-guardrails` · B1 drift gates (`.github/workflows/drift-scan.yml` + `.gitlab/ci/drift-scan.yml`, hourly `plan -detailed-exitcode -refresh-only`) · B2 `aws/cloudtrail-org` · C1 `aws/finops-budget` + `gcp/billing-budget` + `azure/cost-budget` · C2 `aws/resource-scheduler` · D1 `aws/securityhub-baseline` · E1 `aws/mfa-baseline` · E2 `aws/rds-guardrails` · E3 `azure/cis-initiative` · E4 `aws/iam-access-review` · G1 `aws/s3-object-lock` · G2 `aws/backup-baseline` · F1 `aws/alarms-baseline` + `gcp/alert-policies` + `azure/monitor-alerts` + `oci/monitor-alerts` · I1 self-guarding account preconditions (`expected_account_id` / `expected_project_id` / `expected_subscription_id`). All `fmt`/`validate`/`validate-inputs` clean.
>
> Landed since the research pass: dual-provider CI (`TG_CI_PROVIDER`, `.github/` + `.gitlab/ci/` mirrors), locked-plan artifact handoff (GitHub upload/download, GitLab `needs:`), the `tests/` module suite (docs `README.md` §10), the `gena` CLI (docs `cli.md`), OCI parity modules `oci/identity-dynamic-group` · `oci/budget` · `oci/cloud-guard-baseline` (dev + `oci-gov` leaves).
>
> C4 (2026-11-28): **cost-center enforcement — FinOps guardrail tier**. `allow_unattributed` is added to the 4 FinOps budget modules; `false` (default) keeps the cost-control resource (`aws_budgets_budget` + `aws_ce_cost_allocation_tag` on AWS, with verbatim hyphenated CE tag_keys `cost-center`/`data-classification` matching the resource tags; `google_billing_budget`; `azurerm_consumption_budget_subscription`; `oci_budget_budget` + alert rules) with `count = 0/1`; `true` keeps the required-tags contract but renders the budget as null so unattributed spend shows up as empty evidence (`budget_id` = null). Unattributed exceptions are explicit per-leaf, never silent. GCP/Azure provider truth unchanged: `google_billing_budget` enforces labels at the module boundary only (no resource labels/tags argument on the budget itself); Azure consumption budgets expose no tags/labels argument — evidence outputs carry the ownership model.

### Status, verified against the code

The "implemented" list above says **a control exists**. This table checks the *specific resources
each backlog row promised* against `infra/modules/**` (grep of the module source, not the README).
Anything under "Gap" is promised by the research row but **not built**.

| Row | Built and tested | Gap (promised, not present) |
| --- | --- | --- |
| A1 permissions boundary | read + elevated ceilings, `iam:SimulatePrincipalPolicy` required, `*`/`iam:*` rejected | — |
| A2 elevated write role | off by default; broad managed policies rejected (regex bug fixed) | — |
| A3 GCP WIF | pool + GitHub provider scoped to the org, read SA, opt-in write SA, broad roles rejected | — |
| A4 Azure RBAC | read identity (Reader + Monitoring Reader), opt-in write, `Owner` rejected | Microsoft Graph `Directory.Read.All` is **not** granted |
| A5 Kubernetes RBAC | read-only ClusterRole (no secrets, no exec), binding, default-deny NetworkPolicy | the **optional writer role bound to `edit`** does not exist (only a comment mentions it) |
| A6 repo guards | branch protection, required reviews, CODEOWNERS, secret scanning, push protection, Dependabot alerts | **environment approvals** (`github_repository_environment`) not built |
| B1 drift gate | hourly `plan -detailed-exitcode -refresh-only`, both CIs | — |
| B2 org trail | multi-region org trail, log validation, KMS, versioned bucket | — |
| C1 budgets | budget + anomaly monitor/subscription on AWS, GCP, Azure, OCI | `aws_budgets_budget_action` not built |
| C2 scheduler | ASG scale-down/up schedules | RDS and instance stop/start not built |
| C3 / C4 | `required_tags` allow-list, fail-closed tags, `allow_unattributed` guard, with tests | — |
| D1 detection | GuardDuty + Security Hub (+ optional CIS standard) | AWS Config recorder not built |
| E1–E3 | MFA SCP + password policy; RDS hardening; CIS initiative assignment | — |
| E4 stale access | Access Analyzer + IAM user inventory | **no last-used / unused-access review**: `aws_iam_access_advisor` is not a Terraform resource, so this is an inventory only |
| G1 immutable storage | WORM bucket, COMPLIANCE lock, versioning, SSE, public block | lifecycle, cross-region replication and `azure/backup-baseline` not built |
| G2 backup | locked vault + daily plan | — |
| F1 alarms | AWS, GCP, Azure, OCI CPU alarms | — |
| I1–I3 | self-guards (matching and mismatching tested), two-hat convention, command allowlist | — |

Not started: D2, F2, F3, G3, H1 (see the tables below).

```mermaid
flowchart LR
    subgraph Done["Built, tested (terraform test)"]
        A1["A1 A2 A3 A4*"] ~~~ B["B1 B2"] ~~~ C["C1* C2* C3 C4"] ~~~ E["D1* E1 E2 E3 E4* F1 G1* G2 I1 I2 I3"]
    end
    subgraph Partial["Built, with a gap noted above (*)"]
        P["A4 A5 A6 C1 C2 D1 E4 G1"]
    end
    subgraph Todo["Not started"]
        T["D2 F2 F3 G3 H1"]
    end
    Done --> Partial --> Todo
```


### A. Identity & least-privilege (source: integration docs)

These are the most concrete, because the docs publish the exact parameters.

| # | Control | Researched source | Terraform module to build | Key resources |
| --- | --- | --- | --- | --- |
| A1 | **Permissions boundary ceiling** | [AWS doc](https://docs.dave.io/integrations/aws.md) — `permissions_boundary_arn` sets the maximum permissions boundary; must allow `iam:SimulatePrincipalPolicy` | `modules/aws/permissions-boundary` | `aws_iam_policy`, `aws_iam_role` with `permissions_boundary`, role sim self-check |
| A2 | **Elevated write role, off by default** | AWS doc — `enable_elevated_role` creates a separate write role *only when enabled*; default is read-only | extend `aws/identity-oidc` | read role + optional `elevated_role`, `max_session_duration` |
| A3 | **GCP keyless WIF identity** | [GCP doc](https://docs.dave.io/integrations/gcp.md) — WIF pool `dave-pool` + provider `dave-aws` + SA `dave-agent`, `roles/viewer`, attribute condition `attribute.aws_role=='<federation ARN>'` | `modules/gcp/wif-identity` | `google_iam_workload_identity_pool(_provider)`, `google_service_account`, `google_iam_*_binding` |
| A4 | **Azure RBAC identity** | [Azure doc](https://docs.dave.io/integrations/azure.md) — App Registration + **Reader** + **Monitoring Reader** + Graph `Directory.Read.All` (read-only) | `modules/azure/rbac-identity` | `azuread_application`, `azuread_service_principal`, `azurerm_role_assignment` ×2 |
| A5 | **Kubernetes RBAC guardrails** | [K8s doc](https://docs.dave.io/integrations/kubernetes.md) — `dave-agent-read-only` ClusterRole (get/list/watch, **no Secrets, no exec**) + optional `dave-agent-writer` bound to `edit`, used only while a change runs | `modules/kubernetes/rbac-guardrails` | `kubernetes_cluster_role(_binding)`, `kubernetes_service_account`, `kubernetes_network_policy` |
| A6 | **Repository supply-chain guards** | [SOC 2 page](https://www.dave.io/use-cases/soc2-control-closure) (CC8.1 branch protection) + CI/CD blog ("editing a workflow ≠ reading a build") | `modules/github/repo-guardrails` | `github_branch_protection`, `github_repository` secret scanning, Dependabot, CODEOWNERS, environment approvals |

### B. Drift detection (source: [drift-detection](https://www.dave.io/use-cases/drift-detection))

| # | Control | Researched behavior | Module / change |
| --- | --- | --- | --- |
| B1 | **Scheduled refresh-only drift gate** | `terraform plan -detailed-exitcode -refresh-only` hourly; field-level diff; "who changed it" via CloudTrail | ✅ done — hourly scans in `.github/workflows/drift-scan.yml` + `.gitlab/ci/drift-scan.yml` |
| B2 | **Organization-wide audit logging** | SOC 2 CC7.2 "CloudTrail on in every region"; the change shown is `is_multi_region_trail = true` + `enable_log_file_validation = true` | `modules/aws/cloudtrail-org` → multi-region org trail, log-file validation, S3 retention, SSE-KMS |

### C. FinOps (source: [cloud-cost](https://www.[dave.io](https://dave.io)/use-cases/cloud-cost))

| # | Control | [dave.io](https://dave.io) behavior | Module |
| --- | --- | --- | --- |
| C1 | **Budget + anomaly guardrails** | "Confirm on the next bill"; Cost Explorer / Kubecost / CloudZero / Finout | `modules/aws/finops-budget` (`aws_budgets_budget`, `aws_cost_anomaly_subscription`, `aws_budgets_budget_action`) + `modules/gcp/billing-budget` + `modules/azure/cost-budget` |
| C2 | **Off-hours resource scheduler** | `schedule = "weekdays 07:00-20:00"`; "Dev and staging switch off at night" | `modules/aws/resource-scheduler` (`aws_autoscaling_schedule`, RDS/instance stop-start, tag opt-in) |
| C3 | **Right-size + ownership tracing** | `instance_class` change + `tags.owner` per finding | ✅ **Done** (C3, 2026-11-28 — FinOps closure, pure AWS/Azure/GCP/OCI): `required_tags` formalized on `aws/finops-budget`, `aws/resource-scheduler`, `gcp/billing-budget`, `azure/cost-budget`, `oci/budget` (allowed set = root four tags, adversarial `widget` rejected in tests); preconditions fail closed when required tags/labels are missing (`missing-cost-tags`/`missing-cost-labels` fixtures); evidence outputs `cost_allocation_tags` (GCP: `cost_allocation_labels`, since `google_billing_budget` has no resource labels/tags); dev leaves wired via `local.common.mandatory_tags` (root.hcl) |
| C4 | **Cost-center enforcement** | unattributed-cost pull (AWS Cost Explorer / GCP BigQuery billing export) | ✅ **Done** (C4, 2026-11-28 — pure AWS/Azure/GCP/OCI): `allow_unattributed` guard on the 4 budget modules; partial-tag fixtures added; AWS CE tag_keys made verbatim hyphenated to match resource tags; outputs emit null IDs when the guard is on, so unattributed spend is detectable in `budget_id` |
### D. Security findings → code (source: [security](https://www.[dave.io](https://dave.io)/use-cases/security))

| # | Control | [dave.io](https://dave.io) behavior | Module |
| --- | --- | --- | --- |
| D1 | **Threat-detection coverage** | GuardDuty + Security Hub feed the queue | `modules/aws/securityhub-baseline` (`aws_securityhub_*`, `aws_guardduty_detector`, `aws_config_configuration_recorder`) |
| D2 | **Finding → PR remediation** | Wiz/Snyk findings "fixed as code", re-scanned in the raising tool | `modules/security/finding-remediation` (`snyk_*` / `wiz_*`) + Slack→PR→verify wire |

### E. Compliance / SOC 2 (source: [soc2-control-closure](https://www.[dave.io](https://dave.io)/use-cases/soc2-control-closure))

| # | Control | [dave.io](https://dave.io) finding | Module |
| --- | --- | --- | --- |
| E1 | **MFA enforcement** | CC6.1 "MFA on every admin account" | `modules/aws/mfa-baseline` |
| E2 | **RDS encryption + hardening** | CC6.7 "Encryption at rest on RDS" | `modules/aws/rds-guardrails` (`storage_encrypted`, public access, deletion protection, backup retention) |
| E3 | **CIS/SOC2 initiative + evidence export** | "Attach the proof… config snapshot" | `modules/azure/cis-initiative` (`azurerm_policy_set_definition`) + evidence artifact export |
| E4 | **Stale access removal** | CC6.2 "Stale IAM users removed" | `modules/aws/iam-access-review` (last-used + `aws_iam_access_advisor`) |

### F. Observability & SRE (source: [integrations](https://[dave.io](https://dave.io)/integrations) + on-call/CI-CD blog)

| # | Control | Module |
| --- | --- | --- |
| F1 | **Cloud alarm baselines** | `modules/aws/alarms-baseline` (`aws_cloudwatch_*`), `modules/gcp/alert-policies`, `modules/azure/monitor-alerts` |
| F2 | **On-call topology as code** | `modules/pagerduty/oncall` (services, escalation policies, schedules — read-only + JIT) |
| F3 | **SLO / Synthetics monitors** | `modules/datadog/monitors` (`datadog_monitor`, `datadog_synthetics_test`) |

### G. Data & storage integrity (source: Backblaze B2 / Neon integrations + security)

| # | Control | Module |
| --- | --- | --- |
| G1 | **Immutable storage / retention** | `modules/aws/s3-object-lock` (versioning, object lock, lifecycle, cross-region replication) + `modules/azure/backup-baseline` |
| G2 | **Backup with vault lock** | `modules/aws/backup-baseline` (`aws_backup_vault_lock_configuration`, `aws_backup_plan`) |
| G3 | **Read-only storage keys** | `modules/backblaze/key-policy` / `modules/neon/governance` (read-only application-key pattern) |

### H. AI / GPU compute governance (source: Claude / OpenAI / Modal / Nebius integrations)

| # | Control | Module |
| --- | --- | --- |
| H1 | **AI platform guardrails** | `modules/modal/workspace-guardrails` / `modules/openai/org-governance` (API-key governance, spend limits, member access) — the `05-ai-compute.mdc` idea made concrete |

### I. Cross-cutting control patterns (source: harness + AWS Terraform module contract)

| # | Control | Where it fits |
| --- | --- | --- |
| I1 | **Self-guarding modules** — ✅ partially implemented: AWS/GCP/Azure provider modules accept optional `expected_account_id` / `expected_project_id` / `expected_subscription_id` and refuse to plan/apply elsewhere via lifecycle preconditions | `version = "git::…?ref=vX.Y.Z"` pinning + lifecycle preconditions |
| I2 | **Two-hat module interface convention** — ✅ codified: `root.hcl` exposes `identity_contract`; four identity modules follow `enable_elevated* = false` + read/write outputs; contract suite enforces the convention | codify in `root.hcl` + `run_module.sh` gate |
| I3 | **Command allowlist kernel** — ✅ implemented: `PreToolUse.sh` now formally allows `describe-*`/`list-*`/`get-*`, Terraform/Terragrunt plan/validate/read commands, Git read commands, and hook self-check; write-gated escalation still requires saved plan + `CONTROL_ALLOW_APPLY=1` | covered by `tests/hooks/pre_tool_use_test.sh` and CI |

---

## 4. What to do next (from the verified gaps above)

Most of the original sequencing is now built (B1/B2, A1–A3, C1–C4, D1, E1–E4, F1, G1/G2, I1–I3).
The remaining work, cheapest and most valuable first:

1. **Close the promised-but-missing pieces inside existing modules.** Each is a small, testable
   change with an obvious `terraform test` assertion:
   - A6: `github_repository_environment` with required reviewers (the stage-2 approval gate).
   - A5: the optional scoped writer role for `kubernetes/rbac-guardrails`.
   - A4: Graph `Directory.Read.All` for the read identity (needs the `azuread` app-role resources).
   - G1: lifecycle and cross-region replication on `aws/s3-object-lock`.
   - C1/C2/D1: `aws_budgets_budget_action`, RDS/instance stop-start, the AWS Config recorder.
2. **E4 needs a design decision, not code.** "Last used / unused access" is not a Terraform
   resource, so `iam-access-review` can only inventory users and run Access Analyzer. Either
   rename the claim to "inventory + analyzer" or add a data-source/external-check approach.
3. **D2, F2, F3, G3, H1** are new provider families (Wiz/Snyk, PagerDuty, Datadog, Backblaze/Neon,
   Modal/OpenAI). Each adds a provider to pin, lock, test and document; do them one at a time.
4. **Sovereign and ref-pinning follow-ups** in the root README (`§8`): point leaves at tagged git
   refs, add government leaves for the modules that only have commercial ones.

Every item above must land with its own `tests/*.tftest.hcl` runs (a rejecting case and a
passing case) so this table can be re-verified rather than re-asserted.

---

## 5. Caveat

`daveio/app` and its docs are private, so items A3/A4/A5 are reconstructed from the
*published* role/policy details in the public docs (which are quite literal), not from
source code — the same basis used for the controls already built.
