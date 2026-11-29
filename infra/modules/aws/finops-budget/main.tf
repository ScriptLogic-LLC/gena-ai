# FinOps guardrails (build.mdc §3.1 / cloud-cost compliance): a hard monthly cost
# budget with forecast + actual alerts, plus Cost Explorer anomaly detection.
# Findings close only when the saving shows up on the next bill.

# Partition lookup reserved for GovCloud parity (cf. identity-oidc locals.partition).
# tflint-ignore: terraform_unused_declarations
data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}

locals {
  budget_name = "${var.org}-${var.env}-monthly-cost"
  account_id  = var.account_id != "" ? var.account_id : data.aws_caller_identity.current.account_id
}

resource "aws_budgets_budget" "monthly" {
  count        = var.allow_unattributed ? 0 : 1
  name         = local.budget_name
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_limit)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  # Scope to the governed account (defaults to the calling account).
  cost_filter {
    name   = "LinkedAccount"
    values = [local.account_id]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = var.alert_threshold_percent
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_sns_topic_arns  = var.alert_sns_topic_arns
    subscriber_email_addresses = var.alert_email_addresses
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_sns_topic_arns  = var.alert_sns_topic_arns
    subscriber_email_addresses = var.alert_email_addresses
  }

  lifecycle {
    precondition {
      condition     = length(var.alert_sns_topic_arns) > 0 || length(var.alert_email_addresses) > 0
      error_message = "A budget must route alerts somewhere (SNS topic ARN or email address)."
    }
    precondition {
      condition     = alltrue([for k in var.required_tags : contains(keys(var.mandatory_tags), k)])
      error_message = "mandatory_tags must include every required_tags key (C3 cost-allocation contract)."
    }
  }

  tags = merge(var.mandatory_tags, { purpose = "finops-budget" })
}

# FinOps: "confirm on the next bill" — cost-allocation tags activate the
# cost_center cost category. Required tags become resource tags so spend is
# attributable to an owner, and the ownership evidence is visible in Cost
# Explorer (the cost_center dimension). Sensitive: plan-time validation only.
# NOTE: CE tag_key must match the resource tag key verbatim — root uses
# hyphens ("cost-center", "data-classification"), NOT underscores, so
# aws_ce_cost_allocation_tag with "cost_center" would never attribute spend.
resource "aws_ce_cost_allocation_tag" "cost_center" {
  count   = var.allow_unattributed ? 0 : 1
  tag_key = "cost-center"
  status  = "Active"
}

resource "aws_ce_cost_allocation_tag" "owner" {
  count   = var.allow_unattributed ? 0 : 1
  tag_key = "owner"
  status  = "Active"
}

resource "aws_ce_cost_allocation_tag" "data_classification" {
  count   = var.allow_unattributed ? 0 : 1
  tag_key = "data-classification"
  status  = "Active"
}

resource "aws_ce_cost_allocation_tag" "compliance" {
  count   = var.allow_unattributed ? 0 : 1
  tag_key = "compliance"
  status  = "Active"
}

# Cost Explorer anomaly detection (FinOps: "confirm on the next bill").
resource "aws_ce_anomaly_monitor" "service" {
  count             = var.enable_anomaly_alerts ? 1 : 0
  name              = "${var.org}-${var.env}-anomaly-service"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"
}

resource "aws_ce_anomaly_subscription" "service" {
  count            = var.enable_anomaly_alerts && length(var.alert_sns_topic_arns) > 0 ? 1 : 0
  name             = "${var.org}-${var.env}-anomaly-service-sub"
  monitor_arn_list = [aws_ce_anomaly_monitor.service[0].arn]
  frequency        = "IMMEDIATE"
  subscriber {
    type    = "SNS"
    address = var.alert_sns_topic_arns[0]
  }
}