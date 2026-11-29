# gcp/alert-policies

GCP alert policies (backlog F1 / build.mdc §3.5): email notification channel and a CPU
threshold alert policy.

## Compliance
- SOC 2 — CC7.2; ISO 27001 — A.12; NIST 800-53 — SI-4, CA-7

## Inputs
- `org`, `env`, `project_id`, `notification_email`
- optional: `metric_type`, `comparison`, `threshold_value`, `aggregation_alignment_period`, `aggregation_method`, `period_override`, `evaluation_delay`, `trigger_count`, `user_labels`
