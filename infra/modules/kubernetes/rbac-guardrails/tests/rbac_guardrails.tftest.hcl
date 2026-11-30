# Native terraform test fixtures for kubernetes/rbac-guardrails (A5, build.mdc §3.12).
# Read-only ClusterRole (no secrets, no write verbs, no exec) + deny-all NetworkPolicy.
# mock_provider, plan-only, no cluster access.
# Run: terraform init -backend=false && terraform test
mock_provider "kubernetes" {}

variables {
  org = "acme"
  env = "dev"
}

run "cluster_role_grants_only_read_verbs" {
  command = plan
  assert {
    condition     = alltrue([for r in kubernetes_cluster_role_v1.read.rule : alltrue([for v in r.verbs : contains(["get", "list", "watch"], v)])])
    error_message = "The read ClusterRole must contain ONLY get/list/watch verbs — no create/update/delete/patch/exec."
  }
}

run "cluster_role_never_exposes_secrets_or_exec" {
  command = plan
  assert {
    condition     = !anytrue([for r in kubernetes_cluster_role_v1.read.rule : contains(r.resources, "secrets")])
    error_message = "The read ClusterRole must not be able to read Secrets."
  }
  assert {
    condition     = !anytrue([for r in kubernetes_cluster_role_v1.read.rule : anytrue([for x in r.resources : strcontains(x, "exec") || strcontains(x, "portforward") || x == "*"])])
    error_message = "The read ClusterRole must not grant pods/exec, pods/portforward or a wildcard resource."
  }
  assert {
    condition     = !anytrue([for r in kubernetes_cluster_role_v1.read.rule : contains(r.verbs, "*")])
    error_message = "No wildcard verbs."
  }
}

run "binding_ties_the_read_sa_to_the_read_role" {
  command = plan
  assert {
    condition     = kubernetes_cluster_role_binding_v1.read.role_ref[0].kind == "ClusterRole" && kubernetes_cluster_role_binding_v1.read.role_ref[0].name == "acme-dev-read"
    error_message = "The binding must reference the module's own read ClusterRole (not cluster-admin/edit)."
  }
  assert {
    condition     = kubernetes_cluster_role_binding_v1.read.subject[0].name == "acme-dev-read" && kubernetes_cluster_role_binding_v1.read.subject[0].namespace == "default"
    error_message = "The subject must be the read ServiceAccount in the configured namespace."
  }
}

run "network_policy_is_default_deny_both_directions" {
  command = plan
  assert {
    condition     = contains(kubernetes_network_policy_v1.deny_default.spec[0].policy_types, "Ingress") && contains(kubernetes_network_policy_v1.deny_default.spec[0].policy_types, "Egress")
    error_message = "Default-deny must cover both Ingress and Egress."
  }
  assert {
    condition     = length(kubernetes_network_policy_v1.deny_default.spec[0].ingress) == 0 && length(kubernetes_network_policy_v1.deny_default.spec[0].egress) == 0
    error_message = "A deny-all policy must declare no allow rules."
  }
}

run "namespace_is_configurable" {
  command = plan
  variables {
    namespace = "platform"
  }
  assert {
    condition     = kubernetes_service_account_v1.read.metadata[0].namespace == "platform" && kubernetes_network_policy_v1.deny_default.metadata[0].namespace == "platform"
    error_message = "The namespace must flow to the ServiceAccount and the NetworkPolicy."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
