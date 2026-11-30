# KNOWN-BAD fixture for infra/.semgrep/rules/controls-as-code.yaml.
# This file is test data, never applied. Each block must trigger exactly the rule named.
# Lines are asserted by tests/semgrep/run.sh, so keep the layout stable.

# gena-ai-no-hardcoded-account-id
locals {
  acct = "111122223333"
}

# gena-ai-no-hardcoded-secret
resource "aws_db_instance" "x" {
  password = "SuperSecretValue123"
}

# gena-ai-no-auto-approve
locals {
  cmd = "terraform apply -auto-approve"
}

# gena-ai-deny-baseline-first — the way this repo's modules write policy (jsonencode, HCL map)
resource "aws_iam_policy" "allow_all_jsonencode" {
  name = "bad"
  policy = jsonencode({
    Statement = [{ Effect = "Allow", Action = "*", Resource = "*" }]
  })
}

# gena-ai-deny-baseline-first — the JSON-text form
resource "aws_iam_policy" "allow_all_heredoc" {
  name   = "bad2"
  policy = <<-JSON
    { "Statement": [ { "Effect": "Allow", "*": "*" } ] }
  JSON
}
