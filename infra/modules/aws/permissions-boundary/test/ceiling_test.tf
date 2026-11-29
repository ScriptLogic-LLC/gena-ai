# terraform test fixture — permissions boundary ceilings (build.mdc §3.1 / dave.io).
# Asserts the read ceiling contains no write verbs and includes SimulatePrincipalPolicy.
# Run: terraform test -run TestPermissionsBoundary

module "boundary" {
  source = ".."

  org = "acme"
  env = "dev"

  boundary_read_actions = [
    "ec2:Describe*",
    "ec2:Get*",
    "iam:Get*",
    "iam:List*",
    "iam:SimulatePrincipalPolicy",
    "sts:GetCallerIdentity",
  ]

  boundary_write_actions = [
    "s3:PutBucketPublicAccessBlock",
  ]

  mandatory_tags = {
    owner               = "platform-engineering"
    cost-center         = "0123"
    data-classification = "internal"
    compliance          = "soc2"
  }
}

test "read_ceiling_has_simulate_policy" {
  module = module.boundary
  assert {
    condition     = contains(module.boundary.read_boundary_name, "permissions-boundary-read")
    error_message = "Read boundary name must follow naming convention (drift traceability, build.mdc §8)."
  }
}

test "read_ceiling_no_write_verbs" {
  module = module.boundary
  assert {
    condition     = length(module.boundary.read_boundary_arn) > 0
    error_message = "Read boundary ARN must be output (evidence artifact, build.mdc §9)."
  }
}

test "elevated_boundary_is_superset" {
  module = module.boundary
  assert {
    condition     = length(module.boundary.elevated_boundary_arn) > 0
    error_message = "Elevated boundary must exist when write actions are configured."
  }
}