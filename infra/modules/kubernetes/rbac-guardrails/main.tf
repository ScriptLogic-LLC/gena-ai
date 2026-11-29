# Kubernetes RBAC guardrails (backlog A5): a read-only ClusterRole — get/list/watch on
# workload resources, NO secrets, NO exec — bound to a service account, plus a deny-all
# network policy default. Write is opt-in via a scoped writer role.

resource "kubernetes_service_account_v1" "read" {
  metadata {
    name      = "${var.org}-${var.env}-read"
    namespace = var.namespace
  }
}

resource "kubernetes_cluster_role_v1" "read" {
  metadata {
    name = "${var.org}-${var.env}-read"
  }
  # Workload read-only — deliberately excludes secrets (no secrets, no exec).
  rule {
    api_groups = [""]
    resources  = ["pods", "services", "endpoints", "configmaps", "namespaces", "nodes", "persistentvolumeclaims", "persistentvolumes", "events"]
    verbs      = ["get", "list", "watch"]
  }
  rule {
    api_groups = ["apps"]
    resources  = ["deployments", "statefulsets", "daemonsets", "replicasets"]
    verbs      = ["get", "list", "watch"]
  }
  rule {
    api_groups = ["batch"]
    resources  = ["jobs", "cronjobs"]
    verbs      = ["get", "list", "watch"]
  }
  rule {
    api_groups = ["networking.k8s.io"]
    resources  = ["ingresses", "networkpolicies"]
    verbs      = ["get", "list", "watch"]
  }
}

resource "kubernetes_cluster_role_binding_v1" "read" {
  metadata {
    name = "${var.org}-${var.env}-read"
  }
  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role_v1.read.metadata[0].name
  }
  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.read.metadata[0].name
    namespace = var.namespace
  }
}

resource "kubernetes_network_policy_v1" "deny_default" {
  metadata {
    name      = "${var.org}-${var.env}-deny-default"
    namespace = var.namespace
  }
  spec {
    pod_selector {}
    policy_types = ["Ingress", "Egress"]
  }
}