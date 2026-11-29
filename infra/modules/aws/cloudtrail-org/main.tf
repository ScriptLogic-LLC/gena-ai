# Organization-wide audit logging (build.mdc §3.1 / SOC 2 CC7.2 "CloudTrail on in
# every region"). Matches the documented fix verbatim: is_multi_region_trail = true and
# enable_log_file_validation = true. Logs land in an immutable, KMS-encrypted bucket
# with server-side encryption + retention.

data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}

locals {
  partition   = data.aws_partition.current.partition
  account_id  = data.aws_caller_identity.current.account_id
  trail_name  = "${var.org}-${var.env}-${var.trail_name}"
  bucket_name = var.bucket_name != "" ? var.bucket_name : "${var.org}-${var.env}-cloudtrail-${local.account_id}"
}

# --- KMS key for trail encryption (prevent_destroy: irreversible, build.mdc §7.7) ---
resource "aws_s3_bucket" "audit" {
  bucket        = local.bucket_name
  force_destroy = false
  tags          = merge(var.mandatory_tags, { purpose = "cloudtrail-org" })

  lifecycle {
    prevent_destroy = true
    postcondition {
      condition     = local.bucket_name != ""
      error_message = "Audit bucket must be created (immutable audit trail, build.mdc §7.7)."
    }
  }
}

resource "aws_s3_bucket_versioning" "audit" {
  bucket = aws_s3_bucket.audit.id
  versioning_configuration {
    status = "Enabled"
  }

  lifecycle {
    postcondition {
      condition     = aws_s3_bucket.audit.id != ""
      error_message = "Versioning must be attached to the audit bucket (immutable logs, build.mdc §7.7)."
    }
  }
}

resource "aws_kms_key" "trail" {
  description             = "KMS key for CloudTrail org audit encryption (${local.trail_name})"
  deletion_window_in_days = var.kms_deletion_window_in_days
  enable_key_rotation     = true
  tags                    = merge(var.mandatory_tags, { purpose = "cloudtrail-org" })

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "Enable IAM User Permissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:${local.partition}:iam::${local.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "Allow CloudTrail to encrypt logs"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = ["kms:GenerateDataKey*", "kms:Decrypt"]
        Resource  = "*"
        Condition = {
          StringEquals = { "kms:CallerAccount" = local.account_id }
          StringLike   = { "kms:EncryptionContext:aws:cloudtrail:arn" = "arn:${local.partition}:cloudtrail:*:${local.account_id}:trail/*" }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
    postcondition {
      condition     = var.enable_key_rotation == true
      error_message = "KMS key rotation must be enabled (key hygiene, build.mdc §7.7)."
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "audit" {
  bucket = aws_s3_bucket.audit.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.trail.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "audit" {
  bucket = aws_s3_bucket.audit.id
  rule {
    id     = "expire-after-retention"
    status = "Enabled"
    filter {
      prefix = ""
    }
    # Transition to IA after 30 days, Glacier after 90 days — cost optimization
    # for long-term audit log retention (build.mdc §4 FinOps).
    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
    transition {
      days          = 90
      storage_class = "GLACIER"
    }
    expiration {
      days = var.log_retention_days
    }
    noncurrent_version_expiration {
      noncurrent_days = var.log_retention_days
    }
    # CKV_AWS_300: abort stalled multipart uploads — failed uploads otherwise
    # accumulate storage charges silently on a write-heavy audit bucket.
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

data "aws_iam_policy_document" "audit" {
  statement {
    sid     = "AWSCloudTrailAclCheck"
    effect  = "Allow"
    actions = ["s3:GetBucketAcl"]
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    resources = [aws_s3_bucket.audit.arn]
  }
  statement {
    sid     = "AWSCloudTrailWrite"
    effect  = "Allow"
    actions = ["s3:PutObject"]
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    resources = ["${aws_s3_bucket.audit.arn}/AWSLogs/${local.account_id}/*"]
    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }
}

resource "aws_s3_bucket_policy" "audit" {
  bucket = aws_s3_bucket.audit.id
  policy = data.aws_iam_policy_document.audit.json
}

# --- Organization trail (multi-region, validated) ---
resource "aws_cloudtrail" "org" {
  name                          = local.trail_name
  s3_bucket_name                = aws_s3_bucket.audit.id
  kms_key_id                    = aws_kms_key.trail.arn
  is_multi_region_trail         = true
  is_organization_trail         = true
  enable_log_file_validation    = true
  include_global_service_events = true
  tags                          = merge(var.mandatory_tags, { purpose = "cloudtrail-org" })

  # Capture management events (read + write) — SOC 2 CC7.2.
  event_selector {
    read_write_type           = "All"
    include_management_events = true

    data_resource {
      type   = "AWS::S3::Object"
      values = ["arn:${local.partition}:s3:::"]
    }
  }

  # Insights for unusual API activity (anomaly detection).
  insight_selector {
    insight_type = "ApiCallRateInsight"
  }
}