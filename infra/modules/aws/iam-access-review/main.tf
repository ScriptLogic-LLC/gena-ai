data "aws_caller_identity" "current" {}

# Stale access removal (backlog E4 / build.mdc §3.1). Access Analyzer surfaces
# unused-access findings for the evidence trail; IAM users are inventoried for
# periodic stale-access review (CC6.2).

resource "aws_accessanalyzer_analyzer" "this" {
  analyzer_name = var.analyzer_name
  type          = var.type
  tags          = merge(var.mandatory_tags, { purpose = "iam-access-review" })
}

resource "aws_iam_user" "review" {
  for_each = toset(var.iam_user_names)
  name     = each.value
  tags     = merge(var.mandatory_tags, { purpose = "iam-access-review" })
}

resource "terraform_data" "guard" {
  input = data.aws_caller_identity.current.account_id

  lifecycle {
    precondition {
      condition     = var.expected_account_id == null || data.aws_caller_identity.current.account_id == var.expected_account_id
      error_message = "Refusing to run against a different AWS account (self-guarding, I1)."
    }
  }
}
