include "root" {
  path = find_in_parent_folders("root.hcl")
}

# Kubernetes surface (backlog A5): RBAC guardrails. Provider authenticates via the
# cluster kubeconfig (KUBECONFIG / KUBE_* env vars); state lives in a cluster secret.
locals {
  common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
  cloud  = "kubernetes"
  cfg    = local.common.clouds[local.cloud]
  env    = "dev"
}

remote_state {
  backend = "kubernetes"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    secret_suffix = "state"
    namespace     = local.cfg.namespace
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "kubernetes" {}
  EOT
}

terraform {
  source = "../../../../modules/kubernetes/rbac-guardrails"
}

inputs = {
  org       = local.common.org
  env       = local.env
  namespace = local.cfg.namespace
}