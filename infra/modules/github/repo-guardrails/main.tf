# Repository supply-chain guardrails (build.mdc §7 / SOC 2 CC8.1 branch protection +
# secret scanning). dave.io: "editing a workflow is not the same as reading a build" —
# enforces branch protection, required reviews, and secret scanning on every repo.
# Env-scoped evidence naming; the guardrail content itself is intentionally
# environment-invariant (branch protection must not weaken in dev).

resource "github_repository" "this" {
  count      = length(var.repositories)
  name       = var.repositories[count.index]
  visibility = var.visibility

  vulnerability_alerts = var.enable_dependabot

  security_and_analysis {
    advanced_security {
      status = var.enable_advanced_security ? "enabled" : "disabled"
    }
    secret_scanning {
      status = var.enable_secret_scanning ? "enabled" : "disabled"
    }
    secret_scanning_push_protection {
      status = var.enable_push_protection ? "enabled" : "disabled"
    }
  }
}

resource "github_branch_protection_v3" "default" {
  count      = length(var.repositories)
  repository = var.repositories[count.index]
  branch     = var.default_branch
  depends_on = [github_repository.this]

  enforce_admins = true

  required_pull_request_reviews {
    required_approving_review_count = var.required_approving_review_count
    dismiss_stale_reviews           = true
    require_code_owner_reviews      = var.require_code_owner_reviews
  }
}