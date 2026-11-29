data "aws_caller_identity" "current" {}

locals {
  account_ok = var.expected_account_id == null || data.aws_caller_identity.current.account_id == var.expected_account_id
}

# Cloud alarm baselines (backlog F1 / build.mdc §3.1). A CPU alarm is the minimum
# non-silence proof that CloudWatch notifications are wired.

resource "aws_cloudwatch_metric_alarm" "cpu" {
  alarm_name                = "${var.org}-${var.env}-cpu-high"
  namespace                 = var.metric_namespace
  metric_name               = var.metric_name
  comparison_operator       = var.comparison_operator
  threshold                 = var.threshold
  period                    = var.period
  evaluation_periods        = var.evaluation_periods
  datapoints_to_alarm       = var.datapoints_to_alarm
  statistic                 = var.statistic
  dimensions                = var.dimensions
  alarm_actions             = var.alarm_action_arns
  ok_actions                = var.enable_ok_actions ? var.alarm_action_arns : []
  insufficient_data_actions = var.enable_insufficient_data_actions ? var.alarm_action_arns : []
  treat_missing_data        = var.treat_missing_data
  alarm_description         = "CPU utilization is above the governed threshold"

  tags = merge(var.mandatory_tags, { purpose = "alarms-baseline" })
}

resource "terraform_data" "guard" {
  input = data.aws_caller_identity.current.account_id

  lifecycle {
    precondition {
      condition     = var.expected_account_id == null || data.aws_caller_identity.current.account_id == var.expected_account_id
      error_message = "Refusing to run against a different AWS account (self-guarding, I1)."
    }
  }
}
