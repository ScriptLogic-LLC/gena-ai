# CIS initiative outputs (evidence artifacts, build.mdc §8).

output "id" {
  description = "CIS initiative policy set definition ID."
  value       = azurerm_policy_set_definition.cis.id
}

output "assignment_id" {
  description = "CIS initiative policy assignment ID."
  value       = azurerm_subscription_policy_assignment.cis.id
}
