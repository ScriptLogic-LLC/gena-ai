# azure/monitor-alerts

Azure Monitor alerts (backlog F1 / build.mdc §3.6): action group and CPU metric alert.

## Compliance
- SOC 2 — CC7.2; ISO 27001 — A.12; NIST 800-53 — SI-4, CA-7

## Inputs
- `org`, `env`, `resource_group_name`, `target_resource_id`, `notification_email`
- optional: `target_resource_type`, `target_resource_location`, `metric_name`, `metric_namespace`, `metric_dimension_name`, `aggregation`, `operator`, `threshold`, `window_size`, `frequency`, `severity`, `evaluation_frequency`, `mandatory_tags`
