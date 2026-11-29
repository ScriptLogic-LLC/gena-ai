# Keyless GCP identity (build.mdc §3.5 / backlog A3). Workload Identity Federation maps
# GitHub OIDC tokens to a standing read service account — no service-account keys.
# READ is standing; WRITE is opt-in (enable_elevated_service_account).

locals {
  pool_id  = "${var.org}-${var.env}-pool"
  read_sa  = "${var.org}-${var.env}-triagero"
  write_sa = "${var.org}-${var.env}-apply"
}

resource "google_iam_workload_identity_pool" "github" {
  project                   = var.project_id
  workload_identity_pool_id = local.pool_id
  display_name              = "${var.org} ${var.env} GitHub OIDC pool"
  description               = "Workload Identity Federation for keyless GitHub OIDC (build.mdc §5.1)"
  disabled                  = false
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  display_name                       = "GitHub Actions OIDC"
  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.actor"      = "assertion.actor"
    "attribute.repository" = "assertion.repository"
  }
  attribute_condition = "assertion.repository_owner == \"${var.github_org}\""
  oidc {
    issuer_uri        = "https://token.actions.githubusercontent.com"
    allowed_audiences = ["https://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}"]
  }
}

# --- READ identity (standing) -------------------------------------------------
resource "google_service_account" "read" {
  account_id   = local.read_sa
  display_name = "Standing read-only identity (triage + plan)"
  project      = var.project_id
}

# Allow WIF principals from the trusted repo to impersonate the read SA.
resource "google_service_account_iam_binding" "read_wif" {
  service_account_id = google_service_account.read.name
  role               = "roles/iam.workloadIdentityUser"
  members = [
    "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_org}/${var.github_repo}",
  ]
}

resource "google_project_iam_member" "read" {
  for_each = toset(var.read_roles)
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.read.email}"
}

# --- WRITE identity (opt-in) -------------------------------------------------
resource "google_service_account" "write" {
  count        = var.enable_elevated_service_account ? 1 : 0
  account_id   = local.write_sa
  display_name = "JIT elevated write identity (apply)"
  project      = var.project_id
}

resource "google_service_account_iam_binding" "write_wif" {
  count              = var.enable_elevated_service_account ? 1 : 0
  service_account_id = google_service_account.write[0].name
  role               = "roles/iam.workloadIdentityUser"
  members = [
    "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_org}/${var.github_repo}",
  ]
}

resource "google_project_iam_member" "write" {
  for_each = var.enable_elevated_service_account ? toset(var.elevated_roles) : toset([])
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.write[0].email}"

  lifecycle {
    precondition {
      # Belt-and-suspenders behind the variable validation: the write hat must
      # never be able to run with a broad role (§2.2 / §5.1).
      condition = alltrue([
        for r in var.elevated_roles :
        !can(regex("(roles/owner|roles/editor|roles/viewer)$", r))
      ])
      error_message = "Refusing broad role on the JIT write SA (§2.2 / §5.1)."
    }
  }
}

resource "terraform_data" "guard" {
  input = var.project_id

  lifecycle {
    precondition {
      condition     = var.expected_project_id == null || var.project_id == var.expected_project_id
      error_message = "Refusing to run against a different GCP project (self-guarding, I1)."
    }
  }
}
