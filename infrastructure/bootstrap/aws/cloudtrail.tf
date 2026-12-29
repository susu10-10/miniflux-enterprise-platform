# -----------------------------------------------------------------------------
# AWS CloudTrail Management-Events Trail (Bootstrap)
#
# First management-events copy per region is $0 (aws.amazon.com/cloudtrail/pricing).
# Captures IAM, EKS, RDS, Secrets Manager, and S3 control-plane API calls across
# all sessions so IAM Access Analyzer can tighten /ci/gha-apply on 31 Dec.
# Data events are intentionally omitted to keep CloudTrail cost at $0.
# -----------------------------------------------------------------------------

locals {
  cloudtrail_name = "miniflux-management-trail"
  cloudtrail_arn  = "arn:${data.aws_partition.current.partition}:cloudtrail:${var.aws_region}:${data.aws_caller_identity.current.account_id}:trail/${local.cloudtrail_name}"
}

resource "aws_s3_bucket" "cloudtrail" {
  # checkov:skip=CKV_AWS_18:CloudTrail audit log bucket does not require a secondary S3 access-logging bucket (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_144:Single-region dev platform per ADR-002 and cost policy (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_145:FinOps exception — SSE-S3 AES256 ($0) instead of KMS CMK ($1/mo) (docs/security-exceptions.md)
  # checkov:skip=CKV2_AWS_62:CloudTrail log bucket does not require S3 event notifications (docs/security-exceptions.md)
  bucket        = var.cloudtrail_bucket_name
  force_destroy = false
}

resource "aws_s3_bucket_ownership_controls" "cloudtrail" {
  bucket = aws_s3_bucket.cloudtrail.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "cloudtrail" {
  bucket = aws_s3_bucket.cloudtrail.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "cloudtrail" {
  bucket = aws_s3_bucket.cloudtrail.id

  versioning_configuration {
    status = "Enabled"
  }
}

# FinOps exception (docs/security-exceptions.md): SSE-S3 AES256 ($0) instead of KMS CMK ($1/mo)
# trivy:ignore:AVD-AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail" {
  bucket = aws_s3_bucket.cloudtrail.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "cloudtrail" {
  bucket = aws_s3_bucket.cloudtrail.id

  rule {
    id     = "expire-cloudtrail-logs-30d"
    status = "Enabled"

    filter {}

    expiration {
      days = 30
    }

    noncurrent_version_expiration {
      noncurrent_days = 7
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

data "aws_iam_policy_document" "cloudtrail_bucket" {
  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.cloudtrail.arn,
      "${aws_s3_bucket.cloudtrail.arn}/*",
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  statement {
    sid    = "AWSCloudTrailAclCheck"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    actions   = ["s3:GetBucketAcl"]
    resources = [aws_s3_bucket.cloudtrail.arn]

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.cloudtrail_arn]
    }
  }

  statement {
    sid    = "AWSCloudTrailWrite"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }

    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.cloudtrail.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"]

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.cloudtrail_arn]
    }
  }
}

resource "aws_s3_bucket_policy" "cloudtrail" {
  bucket = aws_s3_bucket.cloudtrail.id
  policy = data.aws_iam_policy_document.cloudtrail_bucket.json
}

# FinOps exception (docs/security-exceptions.md): SSE-S3 encryption ($0) and no CloudWatch Logs shipping ($0) for dev management trail.
# trivy:ignore:AVD-AWS-0015
resource "aws_cloudtrail" "management" {
  # checkov:skip=CKV_AWS_35:FinOps exception — SSE-S3 AES256 ($0) instead of KMS CMK ($1/mo) (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_252:FinOps exception — CloudTrail writes directly to S3 ($0) without paid CloudWatch Logs ingestion (docs/security-exceptions.md)
  # checkov:skip=CKV2_AWS_10:FinOps exception — CloudTrail writes directly to S3 ($0) without paid CloudWatch Logs ingestion (docs/security-exceptions.md)
  name                          = local.cloudtrail_name
  s3_bucket_name                = aws_s3_bucket.cloudtrail.id
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true

  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  depends_on = [
    aws_s3_bucket_policy.cloudtrail,
    aws_s3_bucket_public_access_block.cloudtrail,
  ]
}
