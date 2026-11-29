# terraform test fixture — identity read/write split (build.mdc §5.1).
# Asserts the elevated write role is off by default (read-default invariant).
# Run: terraform test -run TestIdentitySplit

module "identity" {
  source = ".."

  org             = "acme"
  env             = "dev"
  github_org      = "acme"
  github_repo     = "infra"
  enable_elevated_role = false
  mandatory_tags = {
    owner               = "platform-engineering"
    cost-center         = "0123"
    data-classification = "internal"
    compliance          = "soc2"
  }
}

test "write_role_absent_when_disabled" {
  module = module.identity
  assert {
    condition     = length(module.identity.write_role_arn) == 0 || can(one(module.identity.write_role_arn[*])) == false
    error_message = "Write role must NOT exist when enable_elevated_role = false (read-default, build.mdc §2.2)."
  }
}

test "read_role_always_present" {
  module = module.identity
  assert {
    condition     = length(module.identity.read_role_arn) > 0
    error_message = "Read role must always exist (standing read identity, build.mdc §5.1)."
  }
}

test "oidc_provider_present" {
  module = module.identity
  assert {
    condition     = length(module.identity.oidc_provider_arn) > 0
    error_message = "OIDC provider must exist (keyless identity, build.mdc §3.2)."
  }
}