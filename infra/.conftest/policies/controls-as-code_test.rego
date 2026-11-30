package gena.controls_test

import rego.v1

import data.gena.controls

# Unit tests for controls-as-code.rego. Run: conftest verify --policy infra/.conftest/policies
# Hermetic (mock plan JSON, no cloud credentials) — this is the GATING check.

all_tags := {
	"owner": "platform-engineering",
	"cost-center": "0123",
	"data-classification": "internal",
	"compliance": "soc2",
}

plan(changes) := {"resource_changes": changes}

test_public_acl_denied if {
	p := plan([{"type": "aws_s3_bucket_acl", "name": "b", "change": {"after": {"acl": "public-read"}}}])
	count(controls.deny) == 1 with input as p
}

test_public_read_write_acl_denied if {
	p := plan([{"type": "aws_s3_bucket_acl", "name": "b", "change": {"after": {"acl": "public-read-write"}}}])
	count(controls.deny) == 1 with input as p
}

test_private_acl_allowed if {
	p := plan([{"type": "aws_s3_bucket_acl", "name": "b", "change": {"after": {"acl": "private"}}}])
	count(controls.deny) == 0 with input as p
}

test_iam_wildcard_action_denied if {
	pol := `{"Statement":[{"Effect":"Allow","Action":["*"],"Resource":"*"}]}`
	p := plan([{"type": "aws_iam_policy", "name": "p", "change": {"after": {"policy": pol}}}])
	count(controls.deny) == 1 with input as p
}

test_iam_wildcard_bare_string_denied if {
	pol := `{"Statement":{"Effect":"Allow","Action":"*","Resource":"*"}}`
	p := plan([{"type": "aws_iam_policy", "name": "p", "change": {"after": {"policy": pol}}}])
	count(controls.deny) == 1 with input as p
}

test_iam_scoped_action_allowed if {
	pol := `{"Statement":[{"Effect":"Allow","Action":["s3:GetObject"],"Resource":"*"}]}`
	p := plan([{"type": "aws_iam_policy", "name": "p", "change": {"after": {"policy": pol}}}])
	count(controls.deny) == 0 with input as p
}

test_aws_budget_missing_all_tags_denied if {
	p := plan([{"type": "aws_budgets_budget", "name": "monthly", "change": {"after": {"tags": {}}}}])
	count(controls.deny) == 4 with input as p
}

test_aws_budget_partial_tags_denied if {
	p := plan([{"type": "aws_budgets_budget", "name": "monthly", "change": {"after": {"tags": {"owner": "x"}}}}])
	count(controls.deny) == 3 with input as p
}

test_aws_budget_all_tags_allowed if {
	p := plan([{"type": "aws_budgets_budget", "name": "monthly", "change": {"after": {"tags": all_tags}}}])
	count(controls.deny) == 0 with input as p
}

test_oci_budget_missing_tags_denied if {
	p := plan([{"type": "oci_budget_budget", "name": "monthly", "change": {"after": {"freeform_tags": {}}}}])
	count(controls.deny) == 4 with input as p
}

test_oci_budget_all_tags_allowed if {
	p := plan([{"type": "oci_budget_budget", "name": "monthly", "change": {"after": {"freeform_tags": all_tags}}}])
	count(controls.deny) == 0 with input as p
}

test_untagged_kms_key_warns_not_denies if {
	p := plan([{"type": "aws_kms_key", "name": "k", "change": {"after": {"enable_key_rotation": true}}}])
	count(controls.deny) == 0 with input as p
	count(controls.warn) == 4 with input as p
}

test_kms_without_rotation_warns if {
	p := plan([{"type": "aws_kms_key", "name": "k", "change": {"after": {"tags": all_tags}}}])
	count(controls.warn) == 1 with input as p
}

test_empty_plan_is_clean if {
	count(controls.deny) == 0 with input as plan([])
	count(controls.warn) == 0 with input as plan([])
}
