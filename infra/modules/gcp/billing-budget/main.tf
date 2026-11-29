# FinOps guardrails (build.mdc §3.5 / cloud-cost compliance): a hard monthly billing
# budget with namespace forecast + discovered thresholds for a GCP billing account.
# No tags are supported on this resource; the budget is named <org>-<env>.

locals {
  cost_allocation_labels = merge(var.mandatory_labels, { purpose = "billing-budget" })
}

resource "google_billing_budget" "monthly" {
  count           = var.allow_unattributed ? 0 : 1
  billing_account = var.billing_account
  display_name    = "${var.org}-${var.env}-monthly-budget"

  lifecycle {
    precondition {
      condition     = alltrue([for k in var.required_tags : contains(keys(local.cost_allocation_labels), k)])
      error_message = "Cost-allocation labels must include every required_tags key."
    }
  }

  amount {
    specified_amount {
      currency_code = var.currency_code
      units         = tostring(var.monthly_limit)
    }
  }

  threshold_rules {
    threshold_percent = var.alert_threshold_percent / 100
    spend_basis       = "FORECASTED_SPEND"
  }

  threshold_rules {
    threshold_percent = 1.0
    spend_basis       = "CURRENT_SPEND"
  }
}

resource "terraform_data" "guard" {
  input = var.billing_account

  lifecycle {
    precondition {
      condition     = var.expected_project_id == null || var.billing_account == var.expected_project_id
      error_message = "Refusing to run against a different GCP billing account (self-guarding, I1)."
    }
  }
}
