# FinOps guardrails (build.mdc §3.3 / cloud-cost): a monthly budget over the
# governed tenancy with forecast + actual alert rules. Findings close only when
# the saving shows on the next bill.

locals {
  budget_name = "${var.org}-${var.env}-monthly-cost"
}

resource "oci_budget_budget" "monthly" {
  compartment_id = var.tenancy_ocid
  display_name   = local.budget_name
  amount         = var.monthly_limit
  reset_period   = "MONTHLY"
  freeform_tags  = var.freeform_tags

  lifecycle {
    precondition {
      condition     = length(var.alert_email_addresses) > 0
      error_message = "A budget must route alerts somewhere (alert_email_addresses)."
    }
    precondition {
      condition     = alltrue([for k in var.required_tags : contains(keys(var.freeform_tags), k)])
      error_message = "freeform_tags must include every required_tags key (C3 cost-allocation contract)."
    }
  }
}

resource "oci_budget_alert_rule" "forecast" {
  budget_id      = oci_budget_budget.monthly.id
  type           = "FORECAST"
  threshold      = var.alert_threshold_percent
  threshold_type = "PERCENTAGE"
  message        = var.alert_message
  recipients     = join(",", var.alert_email_addresses)
}

resource "oci_budget_alert_rule" "actual" {
  budget_id      = oci_budget_budget.monthly.id
  type           = "ACTUAL"
  threshold      = 100
  threshold_type = "PERCENTAGE"
  message        = var.alert_message
  recipients     = join(",", var.alert_email_addresses)
}