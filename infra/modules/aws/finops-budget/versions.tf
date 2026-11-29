terraform {
  required_version = ">= 1.6.0"

  # Version-pinned provider — build.mdc §5.5 / §7.3 (commit .terraform.lock.hcl).
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}