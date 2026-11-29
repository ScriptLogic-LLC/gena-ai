# policy-library

Canonical **data** for controls (build.mdc §1: policy vs data separation). Modules hold the *shape* of policy; these JSON files hold the *content* the modules apply. Keeping deny/allow lists here (rather than inside module code) means the same control module can be re-used across organizations/clouds by swapping data.

| File | Consumed by |
| --- | --- |
| `aws/scp-deny-iam.json` | `modules/aws/scp-deny-baseline` (canonical deny action list) |
| `gcp/deny-permissions.json` | `modules/gcp/org-policy-baseline` (IAM Deny permissions) |
| `azure/deny-public-blob.rule.json` | `modules/azure/policy-baseline` (Policy rule JSON) |

Wire these into a leaf by passing the values as `inputs` (or `terraform` `file()` reads) — never hardcode them into module HCL.

Status: reference data only — the current leaves embed equivalent lists inline (e.g. the GCP leaf's `denied_permissions`, the SCP module's default `deny_actions`); wire via inputs when promoted.
