# azure/cost-budget

FinOps guardrails (build.mdc §3.6 / cloud-cost compliance). A hard monthly subscription budget with forecast + actual thresholds for Azure.

## Compliance
- SOC 2 — CC7.x (system ops); ISO 27001 — A.12 (ops security)
- FinOps budgeting

## Inputs
- `org`, `env`, `subscription_id`, `monthly_limit`, `budget_start_date`, `budget_end_date`, `alert_threshold_percent`, `alert_email_addresses`
- optional: `required_tags` (C3 allow-list), `mandatory_tags`, `allow_unattributed` (C4 guard — set true only for deliberate unattributed exceptions; budget IDs emit null)
