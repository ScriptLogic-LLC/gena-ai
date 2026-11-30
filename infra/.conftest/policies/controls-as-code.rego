package gena.controls

import rego.v1

# Conftest/OPA policies evaluated against `terraform show -json` plan output.
# Run with: conftest test --policy infra/.conftest/policies/ <tfplan.json>
# Unit tests: conftest verify --policy infra/.conftest/policies/
#
# Written in Rego v1 syntax (`contains` / `if`), which `import rego.v1` also
# makes valid on older OPA. These encode build.mdc fail-closed requirements
# as Rego rules operating on Terraform plans.
#
# `terraform show -json tfplan.binary` emits `resource_changes[]`, where each
# entry has `.type`, `.name`, and `.change.after` (for creates/updates).
#
# GATING (`deny` — fails the judge):
#   * public S3 ACLs, wildcard IAM actions
#   * FinOps budgets (C3) missing any of the four mandatory cost-allocation tags
# ADVISORY (`warn` — reported, never fails): broad tag/KMS hygiene on a small
#   calibrated subset, because several legitimate resource types do not support
#   tags or key rotation.
#
# NOT expressible from plan JSON: C4 `allow_unattributed = true` renders the
# budget resource count = 0, so there is nothing in the plan to inspect. C4 is
# enforced by the module's terraform test fixtures and the null `budget_id`
# evidence output instead.

mandatory_tags := ["owner", "cost-center", "data-classification", "compliance"]

# Provider-native tag attribute for each FinOps budget resource type (C3).
budget_tag_attr := {
	"aws_budgets_budget": "tags",
	"oci_budget_budget": "freeform_tags",
}

# --- Deny: public S3 ACLs ---
deny contains msg if {
	some resource in input.resource_changes
	resource.type == "aws_s3_bucket_acl"
	acl := object.get(resource.change.after, "acl", "")
	acl in {"public-read", "public-read-write"}
	msg := sprintf("S3 bucket ACL %s is public (%s) — fail-closed violation", [resource.name, acl])
}

# --- Deny: IAM policy with wildcard action ---
deny contains msg if {
	some resource in input.resource_changes
	resource.type == "aws_iam_policy"
	policy := json.unmarshal(object.get(resource.change.after, "policy", "{}"))
	some statement in as_array(object.get(policy, "Statement", []))
	some action in as_array(object.get(statement, "Action", []))
	action == "*"
	msg := sprintf("IAM policy %s contains wildcard action '*' — fail-closed violation", [resource.name])
}

# --- Deny: FinOps budget without every mandatory tag (C3) ---
deny contains msg if {
	some resource in input.resource_changes
	attr := budget_tag_attr[resource.type]
	tags := object.get(resource.change.after, attr, {})
	some tag in mandatory_tags
	not tags[tag]
	msg := sprintf("FinOps budget %s.%s missing mandatory tag '%s' (C3 cost-allocation contract)", [resource.type, resource.name, tag])
}

# --- Warn: taggable AWS resource without mandatory tags (build.mdc §8) ---
warn contains msg if {
	some resource in input.resource_changes
	resource.type in {"aws_cloudtrail", "aws_kms_key", "aws_iam_role", "aws_organizations_policy", "aws_s3_bucket"}
	tags := object.get(resource.change.after, "tags", {})
	some tag in mandatory_tags
	not tags[tag]
	msg := sprintf("Resource %s.%s missing mandatory tag '%s' (build.mdc §8)", [resource.type, resource.name, tag])
}

# --- Warn: KMS key without rotation (build.mdc §7.7) ---
warn contains msg if {
	some resource in input.resource_changes
	resource.type == "aws_kms_key"
	not object.get(resource.change.after, "enable_key_rotation", false)
	msg := sprintf("KMS key %s does not have key rotation enabled (build.mdc §7.7)", [resource.name])
}

# --- Pass: evidence that baseline controls are present ---
pass contains "Deny baseline SCP present" if {
	some resource in input.resource_changes
	resource.type == "aws_organizations_policy"
	object.get(resource.change.after, "type", "") == "SERVICE_CONTROL_POLICY"
}

pass contains "Read-only (triagero) role present" if {
	some resource in input.resource_changes
	resource.type == "aws_iam_role"
	contains(object.get(resource.change.after, "name", ""), "-triagero")
}

# IAM JSON allows a bare string or an array for Statement/Action.
as_array(x) := x if is_array(x)

as_array(x) := [x] if not is_array(x)
