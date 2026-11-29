# Azure Getting Started

Azure getting started for the Controls-as-Code engine.

## Prerequisites

- An Azure subscription (and, for the sovereign controls, an Azure Government tenant).
- The Azure CLI installed and signed in.

## Configure the Azure CLI

```bash
az login

# Scope to the subscription / management group the control modules govern:
az account set --subscription "<subscription-id>"
az account show
```

The Azure controls (`modules/azure/policy-baseline`, `modules/azure/cost-budget`) read
`TG_AZURE_SUBSCRIPTION_ID` / `TG_AZURE_MANAGEMENT_GROUP_ID` (see `infra/env.example`).
Credentials flow through the provider's own `ARM_*` environment variables — never files.

The Azure leaf `infra/envs/dev/azure/cost-budget/terragrunt.hcl` sets
`alert_email_addresses` from `TG_AZURE_BUDGET_ALERT_EMAILS`
(default `cloudteam@example.com`) because the module requires alert routing to be
configured (see "FinOps wiring" below).

## FinOps wiring (C3 + C4)

`infra/envs/dev/azure/cost-budget/terragrunt.hcl` passes
`mandatory_tags = local.common.mandatory_tags` (defined once in `infra/root.hcl`),
and the module's `required_tags` contract requires every four-tag key
(`owner`, `cost-center`, `data-classification`, `compliance`) to be present —
otherwise `plan` fails before apply. The validated ownership tags surface as the
`cost_allocation_tags` output, which is how cost evidence is assembled per
subscription. Azure consumption budgets expose no tags/labels argument on the
resource itself, so tags are the module-boundary + evidence-output contract.
`allow_unattributed` (C4, default `false`) count-gates the budget off for
deliberate exceptions; the `budget_id` output then emits `null`.

```bash
# Configure the Azure FinOps budget
export TG_AZURE_BUDGET_ALERT_EMAILS="team@example.com"
infra/envs/dev/azure/cost-budget terragrunt plan -out=tfplan.binary
```

## How to use

```bash
# Enable/disable modules with the `gena` CLI (see docs/cli.md)
gena modules list
gena modules enable azure/policy-baseline
```

### Next steps

- Modules: see [README.md](README.md) (§3 "Modules") for the Azure controls.
- Plan → review → locked apply: see "Quick start" in [README.md](README.md) (§5).
- Production identities use Managed Identity / federated credentials (build.mdc §5.1), not static service-principal secrets.

