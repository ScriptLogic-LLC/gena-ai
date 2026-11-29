# aws/finops-budget

FinOps guardrails (build.mdc §3.1 / dave.io cloud-cost). A hard monthly cost budget with
forecast + actual alerts plus Cost Explorer anomaly detection. dave.io closes the finding
only "when the saving shows up on the next bill" — this budget is the tripwire that makes
that visible.

Follow-up (documented, not yet wired): `aws_budgets_budget_action` to auto-apply an SCP on breach (needs an execution role).

## Compliance
- SOC 2 — CC7.x (system ops); ISO 27001 — A.12 (ops security)
- NIST 800-53 — CM-8 (inventory), AU-6 (audit review); FinOps budgeting

## Inputs
- `org`, `env`, `monthly_limit`, `alert_threshold_percent`, `alert_sns_topic_arns`, `alert_email_addresses`, `account_id`, `enable_anomaly_alerts`, `mandatory_tags`
