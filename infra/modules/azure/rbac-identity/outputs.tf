# Azure RBAC identity outputs (evidence artifacts, build.mdc §8).

output "read_application_object_id" {
  description = "Read app registration object ID."
  value       = azuread_application.read.id
}

output "read_service_principal_object_id" {
  description = "Read service principal object ID."
  value       = azuread_service_principal.read.object_id
}

output "read_client_id" {
  description = "Read app registration client (application) ID."
  value       = azuread_application.read.client_id
}

output "write_service_principal_object_id" {
  description = "Elevated write service principal object ID (null when disabled)."
  value       = one(azuread_service_principal.write[*].object_id)
}