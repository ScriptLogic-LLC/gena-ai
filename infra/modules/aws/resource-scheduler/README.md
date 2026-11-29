# aws/resource-scheduler

Off-hours resource scheduler (build.mdc §3.1 / dave.io FinOps "Dev and staging switch off
at night", `schedule = "weekdays 07:00-20:00"`). Scales named Auto Scaling groups to/from
zero on cron recurrences, so non-production workloads cost nothing overnight.

For a full instance/RDS scheduler the AWS Instance Scheduler (EventBridge + Lambda) is a follow-up; this module codifies the ASG dimension declaratively.

## Compliance
- SOC 2 — CC7.x (system ops); ISO 27001 — A.12.1 (ops procedures)
- FinOps — resource utilization / idle elimination

## Inputs
- `org`, `env`, `autoscaling_group_names`, `off_recurrence`, `on_recurrence`, `scale_down_*`, `scale_up_*`, `mandatory_tags`
