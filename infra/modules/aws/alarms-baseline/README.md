# aws/alarms-baseline

Cloud alarm baselines (backlog F1 / build.mdc §3.1): a CPU CloudWatch alarm with
notifications wired to an existing SNS destination.

## Compliance
- SOC 2 — CC7.2; ISO 27001 — A.12; NIST 800-53 — SI-4, CA-7

## Inputs
- `org`, `env`, `alarm_action_arns`
- optional: `metric_namespace`, `metric_name`, `statistic`, `comparison_operator`, `threshold`, `period`, `evaluation_periods`, `datapoints_to_alarm`, `dimensions`, `treat_missing_data`, `enable_ok_actions`, `enable_insufficient_data_actions`, `mandatory_tags`
