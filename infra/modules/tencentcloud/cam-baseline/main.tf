# CAM policy = policy engine for Tencent Cloud (build.mdc §3.9).
# Least privilege + deny dangerous ops; never attach Qcloud*FullAccess.
resource "tencentcloud_cam_policy" "deny_baseline" {
  name        = "${var.org}-${var.env}-deny-baseline"
  description = "Deny dangerous operations (build.mdc §3.9)"
  document = jsonencode({
    version = "2.0"
    statement = [
      { effect = "deny", action = ["cos:DeleteBucket", "kms:DisableKey", "cam:DeleteRole"], resource = ["*"] },
    ]
  })
}

output "policy_id" {
  description = "CAM policy ID (evidence artifact)."
  value       = tencentcloud_cam_policy.deny_baseline.id
}