# Judges — modular DevSecOps pipeline (build.mdc §2.5 / §6.3)

Every judge below runs in the **plan stage** of the two-stage pipeline
(`.github/workflows/controls-plan-apply.yml` and `.gitlab/ci/defaults.yml`). A judge is
either **GATING** (a failure blocks the plan from reaching a reviewer) or **ADVISORY**
(reported, never blocks).

```mermaid
flowchart LR
    PR["Pull request"] --> T["Test suites (always)<br/>run_all.sh · go test · hook tests"]
    T --> G
    subgraph G["GATING — default ON"]
        direction TB
        TF["tflint"] ~~~ CK["Checkov"] ~~~ CF["Conftest<br/>policy unit tests + deny rules"]
    end
    G --> A
    subgraph A["ADVISORY — default OFF"]
        direction TB
        TR["Trivy"] ~~~ SG["Semgrep"] ~~~ TH["TruffleHog"] ~~~ TT["Terratest<br/>(needs AWS dev creds)"]
    end
    A --> P["terragrunt plan → SHA-256 → human review"]
    X["Infracost<br/>documented skip"] -.-> P
```

| Judge | Posture | Variable (default) | Needs credentials? |
| --- | --- | --- | --- |
| Test suites (`run_all.sh`, `go test`, hook tests) | **GATING**, always on | — | no |
| tflint | **GATING** | `TG_JUDGE_TFLINT` (`true`) | no |
| Checkov | **GATING** | `TG_JUDGE_CHECKOV` (`true`) | no |
| Conftest | **GATING** | `TG_JUDGE_CONFTEST` (`true`) | no |
| Trivy | advisory | `TG_JUDGE_TRIVY` (`false`) | no |
| Semgrep | advisory | `TG_JUDGE_SEMGREP` (`false`) | no |
| TruffleHog | advisory | `TG_JUDGE_TRUFFLEHOG` (`false`) | no |
| Terratest | advisory | `TG_JUDGE_TERRATEST` (`false`) | **yes** (dev account) |
| Infracost | documented skip | — | **yes** (not provisioned) |

Set a gating variable to `false` to switch that judge off; set an advisory variable to `true`
to switch it on. The same names work as GitHub *Variables* and GitLab *CI/CD variables*.

## Quick start

```text
# GitHub: Settings → Secrets and variables → Actions → Variables
# GitLab: Settings → CI/CD → Variables
TG_JUDGE_TRUFFLEHOG=true      # turn on one advisory judge
TG_JUDGE_CONFTEST=false       # turn off one gating judge (not recommended)
```

Enable advisory judges **one at a time** and read their output before adding the next:
TruffleHog (secrets in history) first, then Trivy, then Semgrep. Leave Terratest off until a
dev AWS account with the permissions in `terratest.md` exists.

## Judge details

### tflint (GATING)
- Runs `tflint --init`, then `tflint --module` for every directory under `infra/modules/*/*`,
  skipping any module disabled with `gena modules disable` (`infra/.gena-state.json`).
- Config: `.tflint.hcl` (terraform ruleset `recommended`, plus the aws, google and azurerm
  rulesets). There is no ruleset for oci, cloudflare, github, alicloud, tencent or bunny;
  those modules get the bundled terraform ruleset only.
- To accept a finding, add a per-resource `# tflint-ignore: <rule>` comment **with a written
  reason** in the same PR.

### Checkov (GATING)
- Pinned image `bridgecrew/checkov@sha256:68da…` with `--config-file .checkov.yml`, scanning
  `infra/modules`. There is **no** `--soft-fail`: an unlisted finding blocks the merge.
- Baseline (2026-11-26): 44 passed, 8 intentional skips, each with its reason in
  `.checkov.yml`. To accept a new finding, add its ID there with a reason in the same PR.

### Conftest (GATING)
Two parts, because they need different things:

1. **Policy unit tests** — `conftest verify --policy infra/.conftest/policies` runs
   `controls-as-code_test.rego` against mock plan JSON. Hermetic, no credentials, **always runs
   and gates**. These prove the rules themselves are correct (public ACLs, wildcard IAM
   actions and untagged FinOps budgets are denied; compliant input is not).
2. **Real-plan evaluation** — `conftest test` over any `tfplan.json` present. A `deny` hit fails
   the job; a `warn` is reported only. When no plan JSON exists (the read-only stage has no
   credentials to plan with) this part is skipped and says so in `reports/conftest.out`.

Rules that **deny**: public S3 ACLs, wildcard (`*`) IAM actions, and FinOps budgets
(`aws_budgets_budget`, `oci_budget_budget`) missing any of the four mandatory tags.
Rules that only **warn**: missing tags on a small set of taggable AWS resources, and KMS keys
without rotation. See `conftest-semgrep.md` for how to run and extend them.

> The pipeline previously downloaded Conftest from `instrumenta/conftest` v1.0.0, which now
> returns HTTP 404, and the Rego used pre-v1 syntax that conftest 0.71 cannot parse — so the
> judge could never have run. It now installs `open-policy-agent/conftest` 0.71.1 and the
> policy is Rego v1 with 14 unit tests.

### Trivy (advisory)
`aquasecurity/trivy-action` (GitHub) or `aquasec/trivy` (GitLab) in `config` mode over
`infra/modules`, HIGH and CRITICAL only, SARIF output. Never blocks.

### Semgrep (advisory)
Both pipelines run one script, `bash tests/semgrep/scan.sh`, which scans `infra/` with **this
repo's rules** (`infra/.semgrep/rules/controls-as-code.yaml`) **plus** the registry `p/terraform`
set, writes `reports/semgrep-results.sarif`, and exits 1 on any finding (advisory, so the pipelines
swallow it; the count is the signal). It uses a local `semgrep` if present, otherwise the pinned
image `semgrep/semgrep:1.187.0` (immutable tag) via docker.

The rules are regression-tested: `bash tests/semgrep/run.sh` requires every rule to **fire on a
known-bad fixture**, nothing to fire on a clean control, and `infra/` to be clean. It skips with a
message (exit 0) when neither semgrep nor docker is available.

What that testing found, all fixed (the rules had never actually run):
- `paths.include: infra/modules/**.tf` matched **no file**, so 4 of 5 rules were dead. The working
  spelling is `infra/modules/**/*.tf`.
- `pattern-not-inside` did not exclude `sensitive = true` variables; `pattern-not` does.
- The variable rule falsely flagged six settings *about* secrets (`enable_password_policy`,
  `max_password_age`, `enable_secret_scanning`, ...); it now excludes `bool`/`number` types.
- `deny-baseline-first` only matched the JSON text `"*": "*"`; the modules write policy with
  `jsonencode`, so `Action = "*"` is matched too.
- Both pipelines previously passed `>returntocorp/semgrep-hcl`, which is not a ruleset. GitLab's
  `--config >returntocorp/...` was a **shell redirect** (it created a file and gave `--config` no
  value); GitHub used the legacy `returntocorp/semgrep-action@v5` (the repository now lives at
  `semgrep/semgrep-action`; last push 2024-04) with that same invalid config, which also never
  loaded the custom rules. Semgrep itself rejects the config with exit 7 when run locally.

Semgrep ignores any `tests/` directory by default, so the fixtures are copied to a scratch
directory before scanning; the runner fails loudly if fewer than 2 files were scanned.

### TruffleHog (advisory)
Filesystem and history secret scan; never blocks. Authoritative secret scanner; the Semgrep
secret rule is only a cheap backstop.

### Terratest (advisory, needs AWS dev credentials)
`go test -v -timeout 30m ./...` inside `test/terratest/` (its own Go module). Deploys real
resources to a dev account. See `terratest.md`.

### Infracost (documented skip)
Pricing needs cloud credentials, which stage 1 deliberately lacks (no static keys, build.mdc
§7.1). Until a credentialed **read-only** estimate environment exists, the job prints that it
was skipped. It is not wired to fail and is not faked. See `infracost.yml`.

## Reading a judge result

| Where | What |
| --- | --- |
| GitHub | the `advisory-<run_id>` artifact: `reports/*.out`, `results.sarif`, `trivy-results.sarif` |
| GitLab | job artifacts under `reports/` |
| Conftest | `reports/conftest.out` (unit-test summary, then any deny/warn) |
| Contract suite | `reports/contract-suite.out` — last lines give the live inventory |

## Two pipeline facts worth knowing

- **Failures must not be masked by `| tee`.** GitHub's default shell is `bash -e` without
  `pipefail`, so `cmd | tee file` returns `tee`'s exit code and a failing gate would show green.
  The workflow sets `defaults.run.shell: bash` (which adds `pipefail`), and GitLab runs
  `set -o pipefail` before the judges.
- **Test suites are not judges.** `run_all.sh`, `go test ./...` and both hook tests run first
  and always; a failure there stops the run before any judge.

## Current oversight

Counts come from `bash tests/docs_counts.sh`, and `bash tests/docs_counts.sh --check` fails if a
doc states a different number. Run `bash tests/run_all.sh` for the live figures.

| Oversight | Result |
| --- | --- |
| Contract suite + per-module `terraform test` | every module passes; inventory printed on the last line |
| Conftest policy unit tests | 14/14 |
| tflint, Checkov | gating; Checkov baseline 44 passed / 8 intentional skips |
| FinOps budget modules | plan fails if any of the four `required_tags` is missing (C3) or only some are given (C4); `allow_unattributed = true` is the only way to get a null `budget_id` |

## Troubleshooting

- **Conftest: parse errors** — policies must be Rego v1 (`import rego.v1`, `contains`/`if`).
  Check with `conftest verify --policy infra/.conftest/policies`.
- **Conftest: nothing evaluated** — no `tfplan.json` exists; the unit tests still gate.
- **Semgrep: no rules match** — expected today, see the known gap above.
- **Terratest: `context canceled`** — dev-account credentials expired; re-run with fresh OIDC.
- **A gating judge "passes" but should not** — look for a `| tee` without `pipefail`.
- **Disk full during `init`** — every module downloads ~650 MB of providers; set
  `TF_PLUGIN_CACHE_DIR=$HOME/.terraform.d/plugin-cache` (the test scripts already do).

## Promoting an advisory judge to gating

1. Run it for a while with the variable on and read the artifacts.
2. Fix or explicitly accept (with a written reason) every finding.
3. Remove its `continue-on-error` / `|| true`, flip its default to on in **both** CIs, and
   update the table at the top of this file and `admin-operations.md`.
4. Add a test that proves it fails on a known-bad input — a gating judge nobody has seen fail
   is not yet a gate.
