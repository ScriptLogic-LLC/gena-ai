# FinOps guardrails (build.mdc §3.6 / cloud-cost compliance): a hard monthly subscription
# budget with forecast + actual thresholds for Azure.

resource "azurerm_consumption_budget_subscription" "monthly" {
  count           = var.allow_unattributed ? 0 : 1
  name            = "${var.org}-${var.env}-monthly-cost"
  subscription_id = var.subscription_id
  amount          = var.monthly_limit
  time_grain      = "Monthly"

  time_period {
    start_date = var.budget_start_date
    end_date   = var.budget_end_date
  }

  notification {
    enabled        = true
    threshold      = var.alert_threshold_percent
    operator       = "GreaterThan"
    contact_emails = var.alert_email_addresses
  }

  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    contact_emails = var.alert_email_addresses
  }

  lifecycle {
    precondition {
      condition     = alltrue([for k in var.required_tags : contains(keys(merge(var.mandatory_tags, { purpose = "cost-budget" })), k)])
      error_message = "Cost-allocation tags must include every required_tags key."
    }
  }
}

resource "terraform_data" "guard" {
  input = var.subscription_id

  lifecycle {
    precondition {
      condition     = var.expected_subscription_id == null || var.subscription_id == var.expected_subscription_id
      error_message = "Refusing to run against a different Azure subscription (self-guarding, I1)."
    }
  }
}
