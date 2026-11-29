# gcp/billing-budget

FinOps guardrails (build.mdc §3.5 / cloud-cost compliance). A hard monthly billing budget with forecast + actual thresholds for a GCP billing account.

## Compliance
- SOC 2 — CC7.x (system ops); ISO 27001 — A.12 (ops security)
- FinOps budgeting

## Inputs
- `org`, `env`, `billing_account`, `monthly_limit`, `currency_code`, `alert_threshold_percent`
- optional: `required_tags` (C3 allow-list), `mandatory_labels`, `allow_unattributed` (C4 guard — set true only for deliberate unattributed exceptions; budget IDs emit null)
