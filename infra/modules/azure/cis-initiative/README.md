# azure/cis-initiative

CIS/SOC 2 initiative + evidence export (backlog E3 / build.mdc §3.6). Imports the Azure
built-in CIS policy set (`azurerm_policy_set_definition`) and assigns it; the assignment and
definition IDs are the evidence artifact.

## Compliance
- SOC 2 — CC7.2; ISO 27001 — A.12; NIST 800-53 — CA-7; CIS Microsoft Azure Foundations Benchmark

## Inputs
- `org`, `env`, `subscription_id`
- optional: `built_in_display_name`, `enforce`, `assignment_name`
