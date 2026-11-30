# Native terraform test fixtures for gcp/wif-identity — two-hat split
# (build.mdc §5.1, backlog A3): keyless WIF, standing READ SA, opt-in WRITE SA.
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "google" {
  # Computed names are random strings by default and fail the provider's own
  # resource-path validation once a run uses `command = apply`; pin realistic ones.
  mock_resource "google_service_account" {
    defaults = {
      name  = "projects/acme-dev-project/serviceAccounts/acme-dev-triagero@acme-dev-project.iam.gserviceaccount.com"
      email = "acme-dev-triagero@acme-dev-project.iam.gserviceaccount.com"
    }
  }
  mock_resource "google_iam_workload_identity_pool" {
    defaults = {
      name = "projects/123456789/locations/global/workloadIdentityPools/acme-dev-pool"
    }
  }
}

variables {
  org         = "acme"
  env         = "dev"
  project_id  = "acme-dev-project"
  github_org  = "acme"
  github_repo = "infra"
}

run "read_sa_present_write_sa_off_by_default" {
  command = plan
  assert {
    condition     = google_service_account.read.account_id == "acme-dev-triagero"
    error_message = "Standing read service account (triagero) must always exist."
  }
  assert {
    condition     = length(google_service_account.write) == 0 && length(google_service_account_iam_binding.write_wif) == 0
    error_message = "Write SA/binding must NOT exist when enable_elevated_service_account = false (§5.1)."
  }
  assert {
    condition     = length(google_project_iam_member.write) == 0
    error_message = "No write role bindings when the elevated hat is disabled."
  }
}

run "read_sa_defaults_to_viewer" {
  command = plan
  assert {
    condition     = contains(keys(google_project_iam_member.read), "roles/viewer") && length(google_project_iam_member.read) == 1
    error_message = "Read SA must hold exactly roles/viewer by default."
  }
}

run "wif_provider_is_keyless_github_and_owner_scoped" {
  command = plan
  assert {
    condition     = google_iam_workload_identity_pool_provider.github.attribute_condition == "assertion.repository_owner == \"acme\""
    error_message = "WIF provider must be restricted to the trusted GitHub org via attribute_condition."
  }
  assert {
    condition     = one(google_iam_workload_identity_pool_provider.github.oidc).issuer_uri == "https://token.actions.githubusercontent.com"
    error_message = "Issuer must be GitHub's OIDC issuer (no service-account keys)."
  }
  assert {
    condition     = google_iam_workload_identity_pool.github.workload_identity_pool_id == "acme-dev-pool"
    error_message = "Pool id must be <org>-<env>-pool (drift traceability)."
  }
}

run "wif_binding_is_scoped_to_one_repository" {
  command = plan
  # `members` embeds the pool's computed resource name, so it is unknown at plan
  # time. Assert what IS known: the role, and that the binding exists for the SA.
  # (The repo scoping is asserted via the provider's attribute_condition above.)
  assert {
    condition     = google_service_account_iam_binding.read_wif.role == "roles/iam.workloadIdentityUser"
    error_message = "Read SA must be impersonated only via roles/iam.workloadIdentityUser."
  }
}

run "wif_binding_repo_scope_is_applied" {
  command = apply
  assert {
    condition     = endswith(one(google_service_account_iam_binding.read_wif.members), "/attribute.repository/acme/infra")
    error_message = "Impersonation must be bound to the single trusted repository, not the whole pool."
  }
}

run "elevated_opt_in_creates_scoped_write_hat" {
  command = plan
  variables {
    enable_elevated_service_account = true
    elevated_roles                  = ["roles/storage.admin"]
  }
  assert {
    condition     = google_service_account.write[0].account_id == "acme-dev-apply"
    error_message = "enable_elevated_service_account = true must create the apply SA."
  }
  assert {
    condition     = contains(keys(google_project_iam_member.write), "roles/storage.admin")
    error_message = "The scoped elevated role must be bound to the write SA."
  }
}

run "owner_role_on_write_hat_rejected" {
  command = plan
  variables {
    enable_elevated_service_account = true
    elevated_roles                  = ["roles/owner"]
  }
  expect_failures = [var.elevated_roles]
}

run "editor_role_on_write_hat_rejected" {
  command = plan
  variables {
    enable_elevated_service_account = true
    elevated_roles                  = ["roles/editor"]
  }
  expect_failures = [var.elevated_roles]
}

run "viewer_role_on_write_hat_rejected" {
  command = plan
  variables {
    enable_elevated_service_account = true
    elevated_roles                  = ["roles/viewer"]
  }
  expect_failures = [var.elevated_roles]
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}

run "self_guard_rejects_wrong_project" {
  command = plan
  variables {
    expected_project_id = "some-other-project"
  }
  expect_failures = [terraform_data.guard]
}

run "self_guard_accepts_matching_project" {
  command = plan
  variables {
    expected_project_id = "acme-dev-project"
  }
  assert {
    condition     = terraform_data.guard.input == "acme-dev-project"
    error_message = "Guard must pass when project_id matches."
  }
}
