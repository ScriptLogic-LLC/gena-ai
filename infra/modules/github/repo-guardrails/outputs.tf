output "repository_names" {
  description = "Repositories under guardrails (evidence artifact)."
  value       = var.repositories
}

output "protected_repos" {
  description = "Map of repository -> protected branch resources."
  value = {
    for i, name in var.repositories :
    name => github_branch_protection_v3.default[i].id
  }
}