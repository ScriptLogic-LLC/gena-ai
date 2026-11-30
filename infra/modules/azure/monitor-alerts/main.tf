# Azure Monitor alerts (backlog F1 / build.mdc §3.6). The action group is the
# notification endpoint for the metric alert.

resource "azurerm_monitor_action_group" "this" {
  name                = "${var.org}-${var.env}-alerts"
  resource_group_name = var.resource_group_name
  short_name          = substr("${var.org}${var.env}alert", 0, 12)
  tags                = var.mandatory_tags

  email_receiver {
    name          = "email"
    email_address = var.notification_email
  }
}

resource "azurerm_monitor_metric_alert" "cpu" {
  name                     = "${var.org}-${var.env}-cpu-high"
  resource_group_name      = var.resource_group_name
  scopes                   = [var.target_resource_id]
  description              = "CPU utilization is above the governed threshold"
  severity                 = var.severity
  window_size              = var.window_size
  frequency                = var.frequency
  target_resource_location = var.target_resource_location
  target_resource_type     = var.target_resource_type
  tags                     = var.mandatory_tags

  criteria {
    metric_name      = var.metric_name
    metric_namespace = var.metric_namespace
    operator         = var.operator
    threshold        = var.threshold
    aggregation      = var.aggregation
  }

  action {
    action_group_id = azurerm_monitor_action_group.this.id
  }
}


resource "terraform_data" "guard" {
  input = var.target_resource_id

  lifecycle {
    precondition {
      # Ternary, not `||`: Terraform does not short-circuit `||`, so the default
      # (expected_subscription_id = null) would evaluate strcontains(..., null)
      # and fail the plan. strcontains, not contains: target_resource_id is a
      # string, and contains() only accepts a list/set.
      condition     = var.expected_subscription_id == null ? true : strcontains(var.target_resource_id, var.expected_subscription_id)
      error_message = "Refusing to run against a different Azure subscription (self-guarding, I1)."
    }
  }
}
