# kubernetes/rbac-guardrails

Kubernetes RBAC guardrails (backlog A5): a read-only ClusterRole (get/list/watch on workload
resources — **no secrets, no exec**) bound to a service account, plus a deny-all NetworkPolicy
default. The writer role is a follow-on.

## Compliance
- SOC 2 — CC6.1, CC6.3; ISO 27001 — A.9; NIST 800-53 — AC-3, AC-6

## Inputs
- `org`, `env`, `namespace`