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

## Next steps

- Modules: see [README.md](README.md) (§3 "Modules") for the Azure controls.
- Enable/disable modules with the [`gena` CLI](cli.md): `gena modules list`, `gena modules enable azure/policy-baseline`.
- Production identities use Managed Identity / federated credentials (build.mdc §5.1), not static service-principal secrets.

