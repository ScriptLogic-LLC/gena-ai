locals {
  parent = "organizations/${var.org_id}"
}

# Boolean constraints — deny-by-default service hardening (build.mdc §3.5).
resource "google_org_policy_policy" "disable_sa_key_creation" {
  name   = "${local.parent}/policies/iam.disableServiceAccountKeyCreation"
  parent = local.parent
  spec {
    rules {
      enforce = "TRUE"
    }
  }
}

resource "google_org_policy_policy" "require_shielded_vm" {
  name   = "${local.parent}/policies/compute.requireShieldedVm"
  parent = local.parent
  spec {
    rules {
      enforce = "TRUE"
    }
  }
}

resource "google_org_policy_policy" "uniform_bucket_level_access" {
  name   = "${local.parent}/policies/storage.uniformBucketLevelAccess"
  parent = local.parent
  spec {
    rules {
      enforce = "TRUE"
    }
  }
}

# List constraint — only these identity domains may be granted IAM.
resource "google_org_policy_policy" "allowed_member_domains" {
  name   = "${local.parent}/policies/iam.allowedPolicyMemberDomains"
  parent = local.parent
  spec {
    rules {
      values {
        allowed_values = var.allowed_member_domains
      }
    }
  }

  lifecycle {
    precondition {
      condition     = length(var.allowed_member_domains) > 0
      error_message = "allowed_member_domains must not be empty (fail-closed list constraint)."
    }
  }
}

# IAM Deny policy — explicit fail-closed authorization (Google IAM v2).
resource "google_iam_deny_policy" "baseline" {
  provider     = google-beta
  parent       = local.parent
  name         = "org-deny-baseline"
  display_name = "Org deny baseline"

  rules {
    deny_rule {
      denied_principals  = ["principalSet://goog/public:all"]
      denied_permissions = var.denied_permissions
    }
  }

  lifecycle {
    postcondition {
      condition     = length(var.denied_permissions) > 0
      error_message = "Deny policy must contain at least one denied permission (fail-closed, build.mdc §10)."
    }
  }
}

# Outputs moved to outputs.tf (module structure consistency, build.mdc §4).

resource "terraform_data" "guard" {
  input = var.org_id

  lifecycle {
    precondition {
      condition     = var.expected_project_id == null || var.org_id == var.expected_project_id
      error_message = "Refusing to run against a different GCP organization/project (self-guarding, I1)."
    }
  }
}
