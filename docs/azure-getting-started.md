# Azure getting started

How to point the Controls-as-Code engine at an Azure subscription (or an Azure Government one)
without static secrets (build.mdc §5.1: managed identity / federated credentials, never client
secrets).

```mermaid
flowchart LR
    GH["GitHub Actions<br/>(OIDC token)"] -->|federated credential| R["read app + service principal<br/>acme-env-triagero<br/>Reader + Monitoring Reader"]
    GH -.->|"only if enable_elevated = true"| W["write app + service principal<br/>acme-env-apply<br/>Contributor (never Owner)"]
    R --> P["terragrunt plan -out=tfplan.binary"]
    P --> H{"human review"} --> W
```

## 1. Prerequisites

- An Azure subscription (and, for the sovereign controls, an Azure Government tenant).
- The Azure CLI, signed in: `az login`, then `az account set --subscription "<id>"`.
- Permission to create app registrations (the `azuread` provider is used by `rbac-identity`).

## 2. Configuration

Everything is read from environment variables in `infra/root.hcl` (see `infra/env.example`):

```bash
export TG_AZURE_SUBSCRIPTION_ID="00000000-0000-0000-0000-000000000000"   # a bare UUID
export TG_AZURE_REGION=eastus
export TG_AZURE_BUDGET_ALERT_EMAILS="team@example.com"   # comma-separated
az account show                                           # confirm the right subscription
```

Credentials flow through the provider's own `ARM_*` variables or the CLI session; never files.

> **Subscription ID format.** `root.hcl` supplies a **bare UUID**, but the `azurerm` provider needs
> the full `/subscriptions/<uuid>`. The modules `cost-budget`, `policy-baseline`, `cis-initiative`
> and `rbac-identity` accept **either** and normalise it (each has a test for both forms).
> `policy-baseline` and `cis-initiative` previously passed the bare UUID straight through, which
> the provider rejects at plan time, so they could not have planned with the repo's own defaults.

For **Azure Government** use the `azure-gov` cloud entry: `TG_AZURE_GOV_SUBSCRIPTION_ID`,
`TG_AZURE_GOV_REGION` (default `usgovvirginia`); the environment is fixed to `usgovernment`. Only
one Azure Government leaf exists today, `infra/envs/prod/azure-gov/policy-baseline`; there is no
government leaf for the other four modules.

## 3. Modules

| Module | What it enforces |
| --- | --- |
| `azure/policy-baseline` | Custom policy that **denies** public blob access on storage accounts, assigned at subscription scope, or at a management group when `management_group_id` is set (then **only** the management-group assignment is created) |
| `azure/cis-initiative` | Assigns the **built-in** CIS Foundations initiative (looked up by id, not re-created) to the subscription; `enforce = false` makes it audit-only |
| `azure/rbac-identity` | Keyless GitHub-OIDC identity: standing **Reader + Monitoring Reader**; opt-in write identity (`Contributor` by default, `Owner` rejected) |
| `azure/cost-budget` | Monthly consumption budget with required cost-allocation tags (below) |
| `azure/monitor-alerts` | Action group + CPU metric alert; needs `TG_AZURE_RESOURCE_GROUP_NAME`, `TG_AZURE_TARGET_RESOURCE_ID`, `TG_AZURE_ALERT_EMAIL` |

A management-group assignment name is limited to 24 characters by Azure, so `policy-baseline`
names it `<org>-<env>-deny-pub-blob` clamped to 24; the subscription-scope name is longer and is
left unchanged to avoid replacing an existing assignment.

## 4. FinOps wiring (C3 + C4)

`infra/envs/dev/azure/cost-budget/terragrunt.hcl` passes `mandatory_tags = local.common.mandatory_tags`
(defined once in `infra/root.hcl`) and `alert_email_addresses` from `TG_AZURE_BUDGET_ALERT_EMAILS`
(default `cloudteam@example.com`, a placeholder: **replace it**). The module requires all four keys
(`owner`, `cost-center`, `data-classification`, `compliance`) and fails the plan if any is missing.

**Azure consumption budgets have no tags or labels argument**, so unlike AWS and OCI the tags are
not applied to the budget. They are the module-boundary contract plus the validated
`cost_allocation_tags` evidence output. `allow_unattributed` (default `false`) skips the budget for a
deliberate exception, and `budget_id` then becomes `null`.

```bash
cd infra/envs/dev/azure/cost-budget
terragrunt plan -out=tfplan.binary        # review, then:
CONTROL_ALLOW_APPLY=1 terragrunt apply tfplan.binary
```

## 5. Verify locally (no Azure needed)

```bash
cd infra/modules/azure/policy-baseline && terraform init -backend=false && terraform test
bash tests/run_all.sh
```

These use `mock_provider "azurerm"`, so they prove the modules' rules and the provider's schema-level
validation (that is how the 24-character and subscription-ID problems were caught), not live Azure
behaviour.

## Next steps

- Module catalogue: [README.md](README.md) §3. Judges and CI: [judges.md](judges.md).
- Toggle controls with the [`gena` CLI](cli.md): `gena modules disable azure/policy-baseline`.
