# aws/finops-budget

FinOps guardrails (build.mdc §3.1 / cloud-cost compliance). A hard monthly cost budget
with forecast + actual alerts plus Cost Explorer anomaly detection. A finding is
considered closed only when the saving shows up on the next bill — this budget is the
tripwire that makes that visible.

Follow-up (documented, not yet wired): `aws_budgets_budget_action` to auto-apply an SCP on breach (needs an execution role).

## Compliance
- SOC 2 — CC7.x (system ops); ISO 27001 — A.12 (ops security)
- NIST 800-53 — CM-8 (inventory), AU-6 (audit review); FinOps budgeting

## Inputs
- `org`, `env`, `monthly_limit`, `alert_threshold_percent`, `alert_sns_topic_arns`, `alert_email_addresses`, `account_id`, `enable_anomaly_alerts`, `mandatory_tags`
- optional: `required_tags` (C3 allow-list), `allow_unattributed` (C4 guard — set true only for deliberate unattributed exceptions; budget IDs emit null)
