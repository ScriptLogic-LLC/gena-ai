# RAM policy = policy engine for Alibaba Cloud (build.mdc §3.8).
# Least privilege + deny dangerous ops; never attach Aliyun*FullAccess.
resource "alicloud_ram_policy" "deny_baseline" {
  policy_name = "${var.org}-${var.env}-deny-baseline"
  description = "Deny dangerous operations (build.mdc §3.8)"
  force       = true
  policy_document = jsonencode({
    Version = "1"
    Statement = [
      { Effect = "Deny", Action = "oss:DeleteBucket", Resource = "*" },
      { Effect = "Deny", Action = "kms:ScheduleKeyDeletion", Resource = "*" },
      { Effect = "Deny", Action = "ram:DeleteRole", Resource = "*" },
    ]
  })
}

output "policy_id" {
  description = "RAM policy ID (evidence artifact)."
  value       = alicloud_ram_policy.deny_baseline.id
}