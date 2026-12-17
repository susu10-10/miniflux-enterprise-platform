# -----------------------------------------------------------------------------
# Terraform Remote State Bucket (NEVER destroyed during normal cloud sessions)
# Encryption: SSE-S3 (AES256, $0) — FinOps exception documented in
# docs/security-exceptions.md for KMS CMK checks.
# -----------------------------------------------------------------------------

resource "aws_s3_bucket" "tfstate" {
  # checkov:skip=CKV_AWS_18:Single-account dev Terraform state bucket; CloudTrail management events enabled Fri 18 Dec (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_144:Single-region dev platform per ADR-002 and cost policy (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_145:FinOps exception — SSE-S3 AES256 ($0) instead of KMS CMK ($1/mo) (docs/security-exceptions.md)
  # checkov:skip=CKV2_AWS_62:Terraform state bucket does not require S3 event notifications (docs/security-exceptions.md)
  bucket        = var.state_bucket_name
  force_destroy = false
}

resource "aws_s3_bucket_ownership_controls" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

# FinOps exception (docs/security-exceptions.md): SSE-S3 AES256 ($0) instead of KMS CMK ($1/mo)
# trivy:ignore:AVD-AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    id     = "expire-old-state-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 30
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

data "aws_iam_policy_document" "tfstate_tls_only" {
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.tfstate.arn,
      "${aws_s3_bucket.tfstate.arn}/*",
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id
  policy = data.aws_iam_policy_document.tfstate_tls_only.json
}
