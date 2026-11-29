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
