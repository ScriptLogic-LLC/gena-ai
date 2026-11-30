# CLEAN control: a deny policy, a data-source account id, and a non-secret assignment.
data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
}

resource "aws_iam_policy" "deny" {
  name = "ok"
  policy = jsonencode({
    Statement = [{ Effect = "Deny", Action = ["iam:*"], Resource = "*" }]
  })
}

resource "aws_db_instance" "ok" {
  password = var.db_password # a reference, not a literal
}
