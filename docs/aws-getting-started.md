# AWS Getting Started

AWS Getting Started for Controls-as-Code engine.

## Prerequisites

- AWS account with programmatic access
- AWS CLI installed and configured
- AWS CLI configured with proper IAM permissions

### AWS Prerequisites

1. Create IAM User
   ```bash
   aws iam user create --user-name gena-cli
   aws iam attach-user-policy --user-name gena-cli --policy-arn arn:aws:iam::aws:policy/AWSPowerUserAccess
   ```

2. Configure AWS CLI
   ```bash
   aws configure
   # AWS Access Key ID [None]: AKIA...
   # AWS Secret Access Key [None]: wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
   # Default region name [None]: us-east-1
   # Default output format [None]: json
   ```

3. Verify AWS CLI
   ```bash
   aws sts get-caller-identity
   ```

## FinOps wiring (C3 + C4)

`infra/envs/dev/aws/finops-budget/terragrunt.hcl` passes
`mandatory_tags = local.common.mandatory_tags` (defined once in `infra/root.hcl`),
and the module's `required_tags` contract requires every four-tag key
(`owner`, `cost-center`, `data-classification`, `compliance`) to be present —
otherwise `plan` fails before apply. The validated ownership tags surface as the
`cost_allocation_tags` output, which is how cost evidence is assembled per
account. The real budget tags live on `aws_budgets_budget` itself (native `tags`
argument). Cost Explorer attribution is driven by `aws_ce_cost_allocation_tag`
with **verbatim hyphenated** `tag_key`s (`cost-center`, `data-classification`) —
underscored keys would never attribute spend. `allow_unattributed` (C4, default
`false`) count-gates the budget and CE tags off for deliberate exceptions; the
`budget_id` output then emits `null` so the exception is visible.

## Next steps

- Modules: see [README.md](README.md) (§3 "Modules") for the AWS controls.
- Plan → review → locked apply: see "Quick start" in [README.md](README.md) (§5).
- Enable/disable modules with the [`gena` CLI](cli.md): `gena modules list`, `gena modules enable aws/scp-deny-baseline`.
- Production identities use OIDC (build.mdc §5.1), not long-lived IAM access keys.
