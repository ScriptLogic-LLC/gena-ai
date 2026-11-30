# Partition-aware identity bootstrap (build.mdc §3.2 — never hardcode "aws").
# Consumed below via locals.partition; flagged only because interpolation hides
# the reference from the static check.
# tflint-ignore: terraform_unused_declarations
data "aws_partition" "current" {}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  # null (not []) lets AWS compute the thumbprint from the trusted root CA.
  thumbprint_list = length(var.github_oidc_thumbprints) > 0 ? var.github_oidc_thumbprints : null
}

locals {
  partition = data.aws_partition.current.partition
}

# READ identity — standing read-only credential for triage + plan (build.mdc §5.1).
resource "aws_iam_role" "read" {
  name                 = "${var.org}-${var.env}-triagero"
  permissions_boundary = var.permissions_boundary_arn
  max_session_duration = var.max_session_duration
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }
        StringLike = {
          "token.actions.githubusercontent.com:sub" = "repo:${var.github_org}/${var.github_repo}:${var.read_trust_subject_pattern}"
        }
      }
    }]
  })
  tags = merge(var.mandatory_tags, { role = "triagero" })
}

resource "aws_iam_role_policy_attachment" "read" {
  role       = aws_iam_role.read.name
  policy_arn = "arn:${local.partition}:iam::aws:policy/ReadOnlyAccess"
}

# ELEVATED WRITE identity — OFF BY DEFAULT (read-only until a human opts in).
# Branch-locked; only the locked runner assumes it
# after human approval. See §5.1.
resource "aws_iam_role" "write" {
  count                = var.enable_elevated_role ? 1 : 0
  name                 = "${var.org}-${var.env}-apply"
  permissions_boundary = var.permissions_boundary_arn
  max_session_duration = var.max_session_duration
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }
        StringLike = {
          "token.actions.githubusercontent.com:sub" = "repo:${var.github_org}/${var.github_repo}:${var.write_trust_subject_pattern}"
        }
      }
    }]
  })
  tags = merge(var.mandatory_tags, { role = "apply" })
}

resource "aws_iam_role_policy_attachment" "write" {
  count      = var.enable_elevated_role ? length(var.write_policy_arns) : 0
  role       = aws_iam_role.write[0].name
  policy_arn = var.write_policy_arns[count.index]

  lifecycle {
    # Defense in depth behind the variable validation above: belt (validation
    # rejects at plan-input time) plus suspenders (attachment refuses at apply
    # time if a broad ARN ever slips through a module-composition path).
    # This is the module-level enforcement of the §2.2 least-privilege rule —
    # least privilege stops being advisory and becomes structural.
    precondition {
      condition = alltrue([
        !can(regex("[:/](AdministratorAccess|PowerUserAccess|ReadOnlyAccess)$", var.write_policy_arns[count.index])),
      ])
      error_message = "Refusing broad managed policy on the JIT write role: the elevated hat must stay scoped to the control's resource set (§2.2)."
    }
  }
}

# Outputs moved to outputs.tf (module structure consistency, build.mdc §4).