# CIS initiative outputs (evidence artifacts, build.mdc §8).

output "id" {
  description = "CIS initiative (built-in policy set definition) ID that was assigned."
  value       = data.azurerm_policy_set_definition.cis.id
}

output "assignment_id" {
  description = "CIS initiative policy assignment ID."
  value       = azurerm_subscription_policy_assignment.cis.id
}
