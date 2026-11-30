# Native terraform test fixtures for github/repo-guardrails (A6, SOC 2 CC8.1).
# Branch protection + secret scanning on every listed repo.
# mock_provider, plan-only, no GitHub token.
# Run: terraform init -backend=false && terraform test
mock_provider "github" {}

variables {
  org          = "acme"
  env          = "dev"
  repositories = ["infra", "app"]
}

run "every_repo_gets_a_repository_and_a_branch_protection" {
  command = plan
  assert {
    condition     = length(github_repository.this) == 2 && length(github_branch_protection_v3.default) == 2
    error_message = "One repository guardrail and one branch protection per listed repository."
  }
  assert {
    condition     = github_repository.this[0].name == "infra" && github_repository.this[1].name == "app"
    error_message = "Repositories must be governed in the supplied order/names."
  }
}

run "branch_protection_is_strict_by_default" {
  command = plan
  assert {
    condition     = github_branch_protection_v3.default[0].enforce_admins
    error_message = "enforce_admins must be true: admins must not bypass branch protection."
  }
  assert {
    condition     = github_branch_protection_v3.default[0].branch == "main"
    error_message = "Default protected branch must be main."
  }
  assert {
    condition     = one(github_branch_protection_v3.default[0].required_pull_request_reviews).required_approving_review_count == 1 && one(github_branch_protection_v3.default[0].required_pull_request_reviews).require_code_owner_reviews && one(github_branch_protection_v3.default[0].required_pull_request_reviews).dismiss_stale_reviews
    error_message = "Defaults: 1 approving review, CODEOWNERS required, stale reviews dismissed."
  }
}

run "secret_scanning_and_push_protection_on_by_default" {
  command = plan
  assert {
    condition     = one(github_repository.this[0].security_and_analysis).secret_scanning[0].status == "enabled" && one(github_repository.this[0].security_and_analysis).secret_scanning_push_protection[0].status == "enabled"
    error_message = "Secret scanning and push protection must default to enabled."
  }
  assert {
    condition     = github_repository.this[0].vulnerability_alerts
    error_message = "Dependabot vulnerability alerts must default on."
  }
  assert {
    condition     = one(github_repository.this[0].security_and_analysis).advanced_security[0].status == "disabled"
    error_message = "Advanced Security is license-gated and must default off."
  }
}

run "repositories_default_to_private" {
  command = plan
  assert {
    condition     = github_repository.this[0].visibility == "private"
    error_message = "Repositories must default to private."
  }
}

run "protections_are_tunable" {
  command = plan
  variables {
    default_branch                  = "trunk"
    required_approving_review_count = 2
    enable_secret_scanning          = false
  }
  assert {
    condition     = github_branch_protection_v3.default[0].branch == "trunk" && one(github_branch_protection_v3.default[0].required_pull_request_reviews).required_approving_review_count == 2
    error_message = "Branch name and required review count must be configurable."
  }
  assert {
    condition     = one(github_repository.this[0].security_and_analysis).secret_scanning[0].status == "disabled"
    error_message = "enable_secret_scanning = false must disable scanning."
  }
}

run "no_repositories_governs_nothing" {
  command = plan
  variables {
    repositories = []
  }
  assert {
    condition     = length(github_repository.this) == 0 && length(github_branch_protection_v3.default) == 0
    error_message = "An empty repository list must create nothing."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
