# AWS getting started

How to point the Controls-as-Code engine at an AWS account **without static credentials**
(build.mdc §7.1: OIDC → STS, never access keys).

```mermaid
flowchart LR
    GH["GitHub Actions<br/>(OIDC token)"] -->|AssumeRoleWithWebIdentity| R["read role<br/>acme-env-triagero<br/>standing, read-only"]
    GH -.->|"only if enable_elevated_role = true<br/>+ human-approved plan"| W["write role<br/>acme-env-apply<br/>scoped, JIT"]
    R --> P["terragrunt plan<br/>-out=tfplan.binary"]
    P --> H{"human review<br/>of the plan SHA"}
    H --> W
    W --> A["apply tfplan.binary only"]
    B["permissions boundary<br/>read ceiling / elevated ceiling"] -.-> R
    B -.-> W
```

## 1. Prerequisites

- An AWS account you may administer, and its 12-digit ID.
- For the organization-level controls (`scp-deny-baseline`, `mfa-baseline`, `cloudtrail-org`):
  the account must be the **management account** of an AWS Organization.
- Terraform `1.11.4` and Terragrunt `0.75.10` (the versions CI pins), and the AWS CLI.

## 2. Bootstrap the identity (once, by a human, with a temporary session)

Use your normal SSO or console session for this one step; do **not** create an IAM user or an
access key. The bootstrap leaf creates the keyless identities:

```bash
export TG_AWS_ACCOUNT_ID=123456789012        # your account; the repo default is a placeholder
export TG_AWS_REGION=us-east-1
export TG_GITHUB_ORG=acme TG_GITHUB_REPO=infra
aws sts get-caller-identity                  # confirm you are in the account you expect
cd infra/accounts/aws/111122223333           # the bootstrap leaf (identity + state)
terragrunt plan -out=tfplan.binary           # review the plan
CONTROL_ALLOW_APPLY=1 terragrunt apply tfplan.binary
```

What it provides (`modules/aws/identity-oidc`):

| Identity | Exists | Can do |
| --- | --- | --- |
| `<org>-<env>-triagero` (read) | always | `ReadOnlyAccess`, assumed via GitHub OIDC, trust pinned to `repo:<org>/<repo>:ref:refs/heads/main` |
| `<org>-<env>-apply` (write) | **only** with `enable_elevated_role = true` (the module default is `false`) | the scoped policy ARNs you list; **never** `AdministratorAccess`, `PowerUserAccess` or `ReadOnlyAccess`, and no `*` in the trust pattern |

**What this particular leaf does** (`infra/accounts/aws/111122223333/terragrunt.hcl`), read it before
you apply:

- It sets `env = "prod"`, so the roles are named `acme-prod-triagero` and `acme-prod-apply`.
- It sets **`enable_elevated_role = true`**, so it creates the write role, with
  `write_policy_arns = []` (nothing attached yet, so the role can do nothing until you add scoped
  policies). Set it to `false` if you want read-only until a human opts in.
- It declares a `dependency` on `envs/dev/aws/permissions-boundary`; plan and apply that leaf first.
- Its state backend is the S3 bucket named by `TG_STATE_BUCKET` (default `acme-tfstate`) with a
  DynamoDB lock table `acme-tfstate-lock`; both must already exist.
- The `111122223333` in the directory name is a placeholder account. `TG_AWS_ACCOUNT_ID` supplies
  the real one.

The OIDC provider's thumbprint is optional: since July 2024 AWS retrieves it and trusts the root
CA, so leave `github_oidc_thumbprints` empty. If you override it, each entry must be exactly 40 hex
characters.

Add the **permissions boundary** (`modules/aws/permissions-boundary`) so even a mis-attached policy
cannot exceed the ceiling: a read ceiling for the read role and a read-plus-bounded-writes
ceiling for the write role. Pass each ARN to `identity-oidc` as `permissions_boundary_arn`.

## 3. Day-to-day

```bash
cd infra/envs/dev/aws/scp-baseline
terragrunt plan -out=tfplan.binary
sha256sum tfplan.binary                      # reviewers approve this exact plan
CONTROL_ALLOW_APPLY=1 terragrunt apply tfplan.binary
```

`PreToolUse.sh` blocks an `apply` without a saved plan and without `CONTROL_ALLOW_APPLY=1`, and it
blocks `destroy`, `import`, `-auto-approve`, and commands such as `aws iam attach-user-policy`.
CI performs the apply in stage 2 under the write role after approval.

## 4. FinOps wiring (C3 + C4)

`infra/envs/dev/aws/finops-budget/terragrunt.hcl` passes `mandatory_tags = local.common.mandatory_tags`
(defined once in `infra/root.hcl`). The module requires all four keys (`owner`, `cost-center`,
`data-classification`, `compliance`) and **fails the plan** if any is missing, or if no alert
destination is set.

| Input | Meaning |
| --- | --- |
| `monthly_limit`, `alert_threshold_percent` | budget amount and the forecast threshold that alerts |
| `alert_sns_topic_arns` / `alert_email_addresses` | at least one is required |
| `required_tags` | allow-listed to the four root keys; anything else (for example `widget`) is rejected |
| `allow_unattributed` | `false` (default) creates the budget and Cost Explorer tags; `true` skips both and `budget_id` becomes `null`, so the exception is visible |

Cost Explorer attribution uses `aws_ce_cost_allocation_tag` with **hyphenated** keys
(`cost-center`, `data-classification`) that match the resource tags verbatim; underscored keys
would never attribute spend. The leaf ships with `alert_sns_topic_arns = []` and
`alert_email_addresses = []`, so **set one before planning** or the plan is rejected by design.

## 5. Verify locally (no AWS needed)

```bash
cd infra/modules/aws/finops-budget && terraform init -backend=false && terraform test
bash tests/run_all.sh                         # every module, structural + behavioural
```

These use `mock_provider`, so they prove the module's rules, not AWS behaviour. For real-account
checks see [terratest.md](terratest.md) (advisory, needs a dev account).

## Next steps

- Module catalogue: [README.md](README.md) §3. Judges and CI: [judges.md](judges.md).
- Toggle controls with the [`gena` CLI](cli.md): `gena modules disable aws/s3-object-lock`.
