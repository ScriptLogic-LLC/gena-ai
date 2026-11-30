# Conftest + Semgrep (build.mdc §2.5 / §6.3)

| Judge | Posture | Variable (default) | Where the rules live |
| --- | --- | --- | --- |
| **Conftest** (OPA/Rego on the plan) | **GATING** | `TG_JUDGE_CONFTEST` (`true`) | `infra/.conftest/policies/` |
| **Semgrep** (HCL static rules) | advisory, off | `TG_JUDGE_SEMGREP` (`false`) | `infra/.semgrep/rules/controls-as-code.yaml` |

Why two engines? Semgrep matches *source text*, so it cannot reliably say "this resource is
**missing** a tag". Conftest evaluates the **plan JSON**, where every resource and its final
attribute values are explicit, so absence checks are easy. Use each for what it is good at.

## Conftest

```mermaid
flowchart LR
    P["terragrunt plan<br/>-out=tfplan.binary"] --> J["terraform show -json<br/>→ tfplan.json"]
    J --> C{"conftest test<br/>--policy infra/.conftest/policies"}
    C -->|"deny[...]"| F["❌ job fails"]
    C -->|"warn[...]"| W["⚠️ reported only"]
    C -->|"no hits"| OK["✅ pass"]
    U["controls-as-code_test.rego"] --> V{"conftest verify"}
    V -->|"always runs, no plan needed"| G["gating unit tests"]
```

Two entry points:

| Command | Needs a plan? | Gates? | Proves |
| --- | --- | --- | --- |
| `conftest verify --policy infra/.conftest/policies` | no (mock JSON in the `_test.rego`) | **yes** | the rules are correct |
| `conftest test --policy infra/.conftest/policies <tfplan.json>` | yes | `deny` fails, `warn` does not | your actual plan complies |

### Run it locally

```bash
# 1. Policy unit tests (fast, no cloud, no plan)
conftest verify --policy infra/.conftest/policies
#   14 tests, 14 passed, 0 warnings, 0 failures ...

# 2. Evaluate a real plan
cd infra/envs/dev/aws/finops-budget
terragrunt plan -out=tfplan.binary
terraform show -json tfplan.binary > tfplan.json
conftest test --policy ../../../../.conftest/policies --all-namespaces tfplan.json
```

Install with `brew install conftest`, or download from
<https://github.com/open-policy-agent/conftest/releases> (CI pins **0.71.1**). The project used
to live at `instrumenta/conftest`; that v1.0.0 download URL now returns 404.

### What the policy does

| Rule | Level | Triggers on |
| --- | --- | --- |
| Public S3 ACL | **deny** | `aws_s3_bucket_acl` with `public-read` or `public-read-write` |
| Wildcard IAM action | **deny** | `aws_iam_policy` whose JSON has `Action: "*"` (string or list) |
| FinOps budget missing a tag | **deny** | `aws_budgets_budget` (`tags`) or `oci_budget_budget` (`freeform_tags`) lacking any of `owner`, `cost-center`, `data-classification`, `compliance` |
| Missing tag on taggable AWS resource | warn | `aws_cloudtrail`, `aws_kms_key`, `aws_iam_role`, `aws_organizations_policy`, `aws_s3_bucket` |
| KMS key without rotation | warn | `aws_kms_key` with `enable_key_rotation` false or absent |
| Baseline evidence | pass | SCP present; `-triagero` read role present |

**What it cannot check.** `allow_unattributed = true` (C4) makes the budget resource `count = 0`,
so no budget appears in the plan and there is nothing to inspect. That guard is enforced by each
FinOps module's `terraform test` runs and by the null `budget_id` output, not by Rego.
GCP and Azure budgets also have no resource tags, so they are not covered here.

### Write or change a rule

Policies use **Rego v1** (`import rego.v1`; rules are `deny contains msg if { … }`). Add the rule
to `controls-as-code.rego` **and** a passing and a failing case to `controls-as-code_test.rego`:

```rego
# controls-as-code.rego
deny contains msg if {
	some resource in input.resource_changes
	resource.type == "aws_s3_bucket_acl"
	acl := object.get(resource.change.after, "acl", "")
	acl in {"public-read", "public-read-write"}
	msg := sprintf("S3 bucket ACL %s is public (%s)", [resource.name, acl])
}

# controls-as-code_test.rego
test_public_acl_denied if {
	p := {"resource_changes": [{"type": "aws_s3_bucket_acl", "name": "b",
	                            "change": {"after": {"acl": "public-read"}}}]}
	count(controls.deny) == 1 with input as p
}

test_private_acl_allowed if {
	p := {"resource_changes": [{"type": "aws_s3_bucket_acl", "name": "b",
	                            "change": {"after": {"acl": "private"}}}]}
	count(controls.deny) == 0 with input as p
}
```

Always write the **allowed** case as well as the denied one; a rule that denies everything also
passes a denied-only test. Use `object.get(x, "field", default)` for optional fields so an absent
attribute is a miss rather than a crash.

### Troubleshooting
- `rego_parse_error: 'if' keyword is required` means pre-v1 syntax; use `contains` and `if`.
- `0 tests` from `conftest verify`: test names must start with `test_`.
- Nothing evaluated in CI: no `tfplan.json` exists; the unit tests still ran and gated.

## Semgrep (advisory)

Custom rules in `infra/.semgrep/rules/controls-as-code.yaml`:

| Rule id | Severity | Catches |
| --- | --- | --- |
| `gena-ai-no-hardcoded-account-id` | ERROR | the placeholder account IDs `111122223333` / `000000000000` in modules |
| `gena-ai-no-hardcoded-secret` | ERROR | `password`/`token`/`access_key`… assigned a literal of 8+ characters |
| `gena-ai-sensitive-var-for-tokens` | WARNING | variables named like secrets without `sensitive = true` |
| `gena-ai-no-auto-approve` | ERROR | `-auto-approve` anywhere |
| `gena-ai-deny-baseline-first` | ERROR | an allow-all policy: JSON text `"*": "*"` **or** HCL `Action = "*"` |

```bash
# the judge exactly as CI runs it (custom rules + p/terraform, SARIF to reports/)
bash tests/semgrep/scan.sh

# just the custom rules, from the repo root
semgrep --config infra/.semgrep/rules/controls-as-code.yaml infra

# prove the rules still fire (known-bad fixtures + clean control + the real infra/)
bash tests/semgrep/run.sh
```

Install: `pipx install semgrep` or `uv tool install semgrep` (verified with 1.187.0). Without a
local install, `scan.sh` and `run.sh` fall back to the pinned image `semgrep/semgrep:1.187.0` if
docker is running, and otherwise skip with a message rather than pretending to pass.

**Verified.** `tests/semgrep/run.sh` passes: every rule fires on a known-bad fixture, the clean
control (including secret-named `bool`/`number` settings) yields zero findings, and `infra/` is
clean. Writing it exposed that the original rules had never run: the `paths.include` glob
`infra/modules/**.tf` matched no files (use `infra/modules/**/*.tf`), `pattern-not-inside` did not
exclude `sensitive = true`, and `Action = "*"` was not matched. See [judges.md](judges.md).

**Gotchas when writing a rule:**
- Semgrep skips any `tests/` directory by default, so scanning fixtures in place finds nothing
  and *every rule looks clean*. `run.sh` copies them out and fails if fewer than 2 files scan.
- `paths.include` globs are matched against the path relative to the scan root, so run Semgrep
  from the repo root (or pass `infra`), not from inside a module.
- Semgrep's own `p/terraform` set flags one real finding today (`aws-db-instance-no-logging` on
  `rds-guardrails`); the judge is advisory, so it reports and does not block.

Absence checks (a missing tag, a missing `prevent_destroy`) are deliberately **not** Semgrep
rules; they are enforced by module `precondition`s, `terraform test`, and Conftest.
