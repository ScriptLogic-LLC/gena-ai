# azure/policy-baseline

Azure Policy deny effect — the richest native policy engine (build.mdc §3.6). Denies public
blob access on storage accounts, assignable at subscription or management-group scope.

## Compliance
- SOC 2 — CC6.1; ISO 27001 — A.9.4; NIST 800-53 — AC-4, SC-7; CIS Azure — 3.x (storage)

## Gov note (§3.7)
The `azurerm` provider sets `environment = "usgovernment"` in the leaf's generated provider
block; this module is cloud-agnostic and takes the subscription ID of whichever
sovereign/government environment you target.

## Inputs
- `org`, `env`, `subscription_id`, `management_group_id`
- Note: Azure management-plane resources (policy definitions/assignments, management groups)
  do not carry `tags`; enforce §8 tagging via a separate "require tag" Azure Policy.
