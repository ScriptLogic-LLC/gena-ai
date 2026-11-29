# Account-level public-access block (faill-closed defaults, build.mdc §3.1).
resource "aws_s3_account_public_access_block" "this" {
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Managed Config rule: any public read on a bucket is a compliance violation.
resource "aws_config_config_rule" "s3_public_read_prohibited" {
  name        = "${var.org}-${var.env}-s3-public-read-prohibited"
  description = "Deny public read on S3 buckets (build.mdc §3.1)."

  source {
    owner             = "AWS"
    source_identifier = "S3_BUCKET_PUBLIC_READ_PROHIBITED"
  }

  tags = merge(var.mandatory_tags, { purpose = "s3-public-access" })
}

# Outputs moved to outputs.tf (module structure consistency, build.mdc §4).