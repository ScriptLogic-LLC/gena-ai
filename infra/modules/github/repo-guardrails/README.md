# github/repo-guardrails

Repository supply-chain guardrails (build.mdc §7 / SOC 2 CC8.1 branch protection + secret
scanning). dave.io draws the line: reading a build is not editing a workflow — so branch
protection, required reviews, Dependabot, and secret scanning are codified and enforced on
every repo.

> For **pre-existing** repos, `terraform import` the `github_repository.this` and
> `github_branch_protection_v3.default` resources first; this module then manages their
> settings declaratively. Set the repo **owner** at provider level (see leaf), not here.

## Compliance
- SOC 2 — CC8.1 (change management), CC6.6; ISO 27001 — A.14.2 (secure dev)
- NIST 800-53 — CM-3, SA-10; CIS GitHub — branch protection, secret scanning

## Inputs
- `repositories`, `default_branch`, `visibility`, `required_approving_review_count`, `require_code_owner_reviews`, `enable_dependabot`, `enable_advanced_security`, `enable_secret_scanning`, `enable_push_protection`
