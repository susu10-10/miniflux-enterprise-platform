# -----------------------------------------------------------------------------
# Private Amazon ECR Repository (miniflux) & Keyless CI Push Role (/ci/gha-ecr-push)
#
# Lives in infrastructure/bootstrap/aws/ so the registry and signed image history
# survive normal dev EKS cluster teardowns.
# -----------------------------------------------------------------------------

# FinOps exception (docs/security-exceptions.md): AES256 ($0) instead of KMS CMK (~$1/mo).
# trivy:ignore:AVD-AWS-0033
resource "aws_ecr_repository" "miniflux" {
  # checkov:skip=CKV_AWS_136:FinOps exception in docs/security-exceptions.md — AES256 ($0) instead of KMS CMK (~$1/mo)
  name                 = var.ecr_repository_name
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name = var.ecr_repository_name
  }
}

resource "aws_ecr_lifecycle_policy" "miniflux" {
  repository = aws_ecr_repository.miniflux.name

  policy = jsonencode({
    rules = [
      {
        # Why 50, not 10: each release stores the image plus its Cosign signature
        # and SBOM attestation, so 10 artifacts can be only about 3 releases. The
        # count can expire the digest aws-dev still runs, or its signature, and then
        # Kyverno denies new pods. 50 artifacts of ~20 MB cost cents a month.
        rulePriority = 1
        description  = "Keep the 50 most recent image and Cosign artifact manifests"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 50
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}

# --- gha-ecr-push OIDC Role (refs/heads/main ONLY, single ECR repo ONLY) -----

data "aws_iam_policy_document" "gha_ecr_push_trust" {
  statement {
    sid    = "AllowGitHubMainBranchOidc"
    effect = "Allow"

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    actions = ["sts:AssumeRoleWithWebIdentity"]

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${local.github_oidc_sub_prefix}:ref:refs/heads/main"]
    }
  }
}

resource "aws_iam_role" "gha_ecr_push" {
  name                 = "gha-ecr-push"
  path                 = "/ci/"
  description          = "GitHub Actions OIDC role for pushing, Cosign signing, and attesting Miniflux images to ECR from refs/heads/main only."
  max_session_duration = 3600
  assume_role_policy   = data.aws_iam_policy_document.gha_ecr_push_trust.json
}

data "aws_iam_policy_document" "gha_ecr_push" {
  statement {
    sid       = "GetEcrAuthorizationToken"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "PushAndSignMinifluxRepositoryOnly"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeImages",
      "ecr:DescribeRepositories",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = [aws_ecr_repository.miniflux.arn]
  }
}

resource "aws_iam_role_policy" "gha_ecr_push" {
  name   = "gha-ecr-push-miniflux-only"
  role   = aws_iam_role.gha_ecr_push.id
  policy = data.aws_iam_policy_document.gha_ecr_push.json
}
