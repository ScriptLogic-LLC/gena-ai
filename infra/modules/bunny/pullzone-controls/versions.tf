terraform {
  required_version = ">= 1.6.0"
  required_providers {
    bunny = {
      # CONTRACT: reference-only. The public registry carries no usable
      # BunnyWay/* provider: "BunnyWay/terraform-provider-bunny" fails
      # Terraform's type-name rule; the shortened "BunnyWay/bunny" is not
      # published. This module stays unpinned (§7.3) until the canonical
      # source is confirmed — see tests/lib/run_module.sh.
      # CONTRACT: reference-only. The public registry carries no usable BunnyWay/* provider.
# The repo-style name fails Terraform's type-name rule (Terraform requires
# provider sources to not include the `terraform-provider-` prefix).
# The shortened `BunnyWay/bunny` is not published. Pin a version after resolving
# the registry (§7.3).
source = "BunnyWay/terraform-provider-bunny"
    }
  }
}