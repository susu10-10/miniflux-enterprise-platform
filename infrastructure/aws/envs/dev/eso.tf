# -----------------------------------------------------------------------------
# External Secrets Operator (ESO) EKS Pod Identity
#
# Scoped strictly to this environment's single RDS-managed Secrets Manager ARN
# (zero wildcards). Any ExternalSecret requesting another secret receives
# AccessDeniedException from AWS Secrets Manager (SEC-013 negative proof).
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "eso_pod_identity_trust" {
  statement {
    sid    = "AllowEksPodIdentityAssumeRole"
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    actions = [
      "sts:AssumeRole",
      "sts:TagSession",
    ]
  }
}

resource "aws_iam_role" "eso_secrets_read" {
  name                 = "miniflux-${var.env}-eso-secrets-read"
  path                 = "/miniflux/"
  assume_role_policy   = data.aws_iam_policy_document.eso_pod_identity_trust.json
  permissions_boundary = data.aws_iam_policy.miniflux_permissions_boundary.arn

  tags = merge(module.tags.tags, {
    Name    = "miniflux-${var.env}-eso-secrets-read"
    Purpose = "eso-rds-secrets-manager-read"
  })
}

data "aws_iam_policy_document" "eso_secrets_read" {
  statement {
    sid    = "ReadOnlyMinifluxRdsSecret"
    effect = "Allow"
    actions = [
      "secretsmanager:DescribeSecret",
      "secretsmanager:GetSecretValue",
    ]
    resources = [
      module.postgres.db_master_user_secret_arn,
    ]
  }
}

resource "aws_iam_role_policy" "eso_secrets_read" {
  name   = "miniflux-${var.env}-eso-secrets-read"
  role   = aws_iam_role.eso_secrets_read.id
  policy = data.aws_iam_policy_document.eso_secrets_read.json
}

resource "aws_eks_pod_identity_association" "eso_secrets_read" {
  cluster_name    = module.eks.cluster_name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.eso_secrets_read.arn

  tags = module.tags.tags
}
