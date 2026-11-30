# Terratest — integration tests against a real AWS dev account (build.mdc §6)

Terratest is a Go framework that **applies a real module to a dev AWS account, asserts on the
result, and destroys it**. It is the only layer here that talks to a real cloud, which is why it
is **advisory** (`TG_JUDGE_TERRATEST`, default off) and never gates the pipeline.

```mermaid
sequenceDiagram
    participant CI as CI / developer
    participant TT as go test (test/terratest)
    participant TF as terraform (module under test)
    participant AWS as AWS dev account
    CI->>TT: go test -v -run TestX ./...
    TT->>TF: InitAndApply (unique names)
    TF->>AWS: create real resources
    TT->>TF: read outputs
    TT->>AWS: SDK calls (DescribeTrails, GetKeyRotationStatus…)
    AWS-->>TT: actual state
    TT->>TT: assert
    Note over TT,TF: defer terraform.Destroy — runs even when an assertion fails
    TT->>TF: Destroy
    TF->>AWS: delete resources
```

## How it relates to `terraform test`

| | `terraform test` (every module) | Terratest (3 modules) |
| --- | --- | --- |
| Cloud | `mock_provider`, nothing real | real AWS dev account |
| Credentials | none | required |
| Proves | the module's own rules and the provider's schema validation | the control actually works in AWS |
| Speed | seconds | minutes; `-timeout 30m` |
| Gate | yes | no (advisory) |

Run `terraform test` first (`bash tests/run_all.sh`); use Terratest to confirm behaviour a mock
cannot show, such as "the trail is really multi-region" or "key rotation is really on".

## The tests

`test/terratest/` is its **own Go module** (`gena-ai/terratest`, `go 1.22`), separate from the
CLI's module, so the repo-root `go test ./...` never runs it.

| Test | Module | Asserts |
| --- | --- | --- |
| `TestSCPDenyBaseline` | `aws/scp-deny-baseline` | policy ID exists; document contains `iam:*` and `sts:*`; does **not** contain `FullAWSAccess` |
| `TestCloudTrailOrg` | `aws/cloudtrail-org` | trail is multi-region **and** organization; log-file validation on; actively logging; KMS key rotation on; trail encrypted with a KMS key |
| `TestIdentityOIDC` | `aws/identity-oidc` | read role ARN present; write role ARN **empty** while `enable_elevated_role = false`; OIDC provider ARN present |

Each test applies with a `defer terraform.Destroy(...)`, and the SCP and CloudTrail tests add a
`random.UniqueId()` to the policy or trail name so parallel runs do not collide.

## Prerequisites

1. A **dev** AWS account. Never point this at production: the tests create a real SCP, IAM roles
   and an OIDC provider, a CloudTrail trail, an S3 bucket and a KMS key.
2. Credentials via an OIDC role (preferred) or `AWS_*` environment variables.
3. Permissions in that account: `organizations:*`, `iam:*`, `cloudtrail:*`, `s3:*`, `kms:*`.
   `TestSCPDenyBaseline` and `TestCloudTrailOrg` additionally need the account to be the
   **management account** of an AWS Organization, because they create an SCP and an
   organization trail.

## Run

```bash
export AWS_PROFILE=dev-admin
export AWS_DEFAULT_REGION=us-east-1
cd test/terratest
go test -v -run TestIdentityOIDC ./...      # one test
go test -v -timeout 30m ./...               # all three
```

In CI set `TG_JUDGE_TERRATEST=true`; output is saved to `reports/terratest.out`. The job
swallows the exit code (`|| true`), so a Terratest failure appears in the log but does not fail
the pipeline.

## Adding a test

1. Add `test/terratest/<name>_test.go`, following an existing test.
2. Set `TerraformDir` to `../../infra/modules/<cloud>/<name>`.
3. In `Vars`, use **exactly** the module's declared variable names. A name that is not declared
   fails at apply with "Value for undeclared variable"; the CloudTrail test passed
   `kms_deletion_window` (the variable is `kms_deletion_window_in_days`) and so could never have
   run. Check yours with `grep '^variable' infra/modules/<cloud>/<name>/variables.tf`.
4. `defer terraform.Destroy(t, options)` **before** `InitAndApply`.
5. Assert on outputs, and on the real resource through the AWS SDK where an output cannot prove it.
6. `cd test/terratest && go vet ./... && gofmt -l .` must be clean.

## Cleanup after an interrupted run

`defer Destroy` runs when an assertion fails, but not if the process is killed.

**These tests apply in the real module directory**, not a temporary copy: `TerraformDir` points
straight at `infra/modules/<cloud>/<name>`. Two consequences:

- Local state (`terraform.tfstate`, gitignored) is written **inside that module directory**. After
  an interrupted run, recover with `cd infra/modules/<cloud>/<name> && terraform destroy` using the
  same `-var` values the test passed, **before** running the test again.
- A Terratest run and `bash tests/run_all.sh` both use that directory (`init -backend=false`), so
  do not run them at the same time.

If the state file is gone, find leftovers by name in the console: SCPs named
`acme-dev-scp-deny-*`, trails named `acme-dev-org-audit-*` with their
`acme-dev-cloudtrail-<account>` bucket and KMS key, and the `acme-dev-triagero` role with its OIDC
provider. (Switching `TerraformDir` to a `test_structure.CopyTerraformFolderToTemp` copy would
remove this hazard; it is not done yet.)

## Status

These tests have **not been run against a real account** in this repository (no dev account is
provisioned), so treat them as unproven until a run passes. Do not enable `TG_JUDGE_TERRATEST`
until one exists.
