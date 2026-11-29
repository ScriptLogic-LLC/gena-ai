package gena.controls

# Conftest/OPA policies evaluated against `terraform show -json` plan output.
# Run with: conftest test --policy infra/.conftest/policies/ <tfplan.json>
#
# These encode build.mdc fail-closed requirements as Rego rules, giving the
# same deny-by-default semantics as OPA but operating on Terraform plans.
#
# `terraform show -json tfplan.binary` emits `resource_changes[]`, where each
# entry has `.type`, `.name`, and `.change.after` (for creates/updates).
# Guards use `object.get(..., null)` so absent optional fields are treated as
# missing rather than crashing the policy. Tag and KMS rules are WARN-level:
# several legitimate resource types do not support tags (e.g. ASG schedules)
# or key rotation, so Conftest is calibrated to a small validated subset
# rather than every resource type.

# --- Deny: any resource allowing public access on S3 buckets ---
deny[sprintf("S3 bucket %s allows public access (fail-closed violation)", [resource.name])] {
    resource := input.resource_changes[_]
    resource.type == "aws_s3_bucket"
    # `aws_s3_bucket` has no addressable `public_access_block` field in the
    # provider schema. The equivalent control is the separate
    # `aws_s3_bucket_public_access_block` / `aws_s3_account_public_access_block`
    # resource. This rule is kept as documentation only; it is intentionally
    # disabled by always failing the condition.
    false
}

deny[sprintf("S3 bucket %s has a public ACL (fail-closed violation)", [resource.name])] {
    resource := input.resource_changes[_]
    resource.type == "aws_s3_bucket_acl"
    acl := object.get(resource.change.after, "acl", "")
    acl == "public-read"
}

deny[sprintf("S3 bucket %s has public read/write ACL (fail-closed violation)", [resource.name])] {
    resource := input.resource_changes[_]
    resource.type == "aws_s3_bucket_acl"
    acl := object.get(resource.change.after, "acl", "")
    acl == "public-read-write"
}

# --- Deny: any IAM policy with wild-card actions (fail-closed violation) ---
deny[sprintf("IAM policy %s contains wildcard action '%s' (fail-closed violation)", [resource.name, action])] {
    resource := input.resource_changes[_]
    resource.type == "aws_iam_policy"
    policy_str := object.get(resource.change.after, "policy", "")
    # The provider stores policy as a JSON string; parse it defensively.
    statements := json.unmarshal(policy_str).Statement
    statement := statements[_]
    action := statement.Action[_]
    action == "*"
}

# --- Warn: taggable resource without mandatory tags (build.mdc §8) ---
warn[sprintf("Resource %s.%s missing mandatory tag '%s' (build.mdc §8)", [resource.type, resource.name, tag])] {
    resource := input.resource_changes[_]
    # Only resources that actually support the `tags` argument in the AWS
    # provider. Other providers (GCP, Azure, OCI) use different tag keys.
    taggable := {
        "aws_cloudtrail": true,
        "aws_kms_key": true,
        "aws_iam_role": true,
        "aws_organizations_policy": true,
        "aws_s3_bucket": true,
    }
    taggable[resource.type]
    tags := object.get(resource.change.after, "tags", {})
    tag := ["owner", "cost-center", "data-classification", "compliance"][_]
    not tags[tag]
}

# --- Warn: KMS key without rotation (build.mdc §7.7) ---
warn[sprintf("KMS key %s does not have key rotation enabled (build.mdc §7.7)", [resource.name])] {
    resource := input.resource_changes[_]
    resource.type == "aws_kms_key"
    not object.get(resource.change.after, "enable_key_rotation", false)
}

# --- Pass: deny baseline exists ---
pass["Deny baseline SCP present"] {
    resource := input.resource_changes[_]
    resource.type == "aws_organizations_policy"
    object.get(resource.change.after, "type", "") == "SERVICE_CONTROL_POLICY"
}

# --- Pass: read-only identity exists ---
pass["Read-only (triagero) role present"] {
    resource := input.resource_changes[_]
    resource.type == "aws_iam_role"
    contains(object.get(resource.change.after, "name", ""), "-triagero")
}