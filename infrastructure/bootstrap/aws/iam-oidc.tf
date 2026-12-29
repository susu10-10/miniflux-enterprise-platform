# -----------------------------------------------------------------------------
# GitHub Actions OIDC Identity Provider & Keyless CI Roles
#
# Both OIDC trust policies (gha_plan_trust and gha_apply_trust) were authored
# AI-off with exact StringEquals matching on aud and sub, and red-teamed.
# CI roles live under /ci/ (isolated from workload roles under /miniflux/).
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  # Matches GitHub's immutable OIDC subject format (use_immutable_subject = true)
  # verified via: gh api repos/<org>/<repo>/actions/oidc/customization/sub
  github_oidc_sub_prefix = "repo:${var.github_org}@${var.github_org_id}/${var.github_repo}@${var.github_repo_id}"
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# --- Permissions Boundary ----------------------------------------------------
# Attached to gha-apply AND enforced on any IAM role gha-apply creates under
# /miniflux/. Hard-blocks IAM users/static keys, AWS Organizations/Control
# Tower (which terminate the AWS Free Plan), and boundary tampering.

data "aws_iam_policy_document" "miniflux_permissions_boundary" {
  # checkov:skip=CKV_AWS_107:Bounded temporary Week 2 permissions boundary; tightened 2026-12-31 via IAM Access Analyzer (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_108:Bounded temporary Week 2 permissions boundary; tightened 2026-12-31 via IAM Access Analyzer (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_109:IAM actions scoped to /miniflux/* path and boundary-enforced (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_110:IAM PassRole/CreateRole scoped to /miniflux/* with boundary enforcement (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_111:Bounded temporary Week 2 permissions boundary; tightened 2026-12-31 via IAM Access Analyzer (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_356:Platform services require wildcard resource in boundary ceiling; tightened 2026-12-31 (docs/security-exceptions.md)
  statement {
    sid    = "AllowMinifluxPlatformServices"
    effect = "Allow"
    actions = [
      "autoscaling:*",
      "cloudtrail:*",
      "ec2:*",
      "ecr:*",
      "eks:*",
      "eks-auth:AssumeRoleForPodIdentity",
      "elasticloadbalancing:*",
      "events:*",
      "guardduty:*",
      "kms:*",
      "logs:*",
      "rds:*",
      "secretsmanager:*",
      "sts:GetCallerIdentity",
      "tag:*",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "AllowScopedMinifluxS3Buckets"
    effect = "Allow"
    actions = [
      "s3:CreateBucket",
      "s3:DeleteBucket",
      "s3:DeleteObject",
      "s3:GetBucket*",
      "s3:GetEncryptionConfiguration",
      "s3:GetLifecycleConfiguration",
      "s3:GetObject",
      "s3:GetObjectVersion",
      "s3:ListBucket",
      "s3:ListBucketVersions",
      "s3:PutBucket*",
      "s3:PutEncryptionConfiguration",
      "s3:PutLifecycleConfiguration",
      "s3:PutObject",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::miniflux-*",
      "arn:${data.aws_partition.current.partition}:s3:::miniflux-*/*",
    ]
  }

  statement {
    sid    = "AllowScopedIamUnderMinifluxPath"
    effect = "Allow"
    actions = [
      "iam:AttachRolePolicy",
      "iam:CreateOpenIDConnectProvider",
      "iam:CreatePolicy",
      "iam:CreatePolicyVersion",
      "iam:CreateRole",
      "iam:DeleteOpenIDConnectProvider",
      "iam:DeletePolicy",
      "iam:DeletePolicyVersion",
      "iam:DeleteRole",
      "iam:DeleteRolePolicy",
      "iam:DetachRolePolicy",
      "iam:Get*",
      "iam:List*",
      "iam:PassRole",
      "iam:PutRolePolicy",
      "iam:Tag*",
      "iam:Untag*",
      "iam:UpdateAssumeRolePolicy",
      "iam:UpdateRole",
      "iam:UpdateRoleDescription",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/miniflux/*",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/miniflux/*",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/*",
    ]
  }

  statement {
    sid    = "ReadAwsManagedEksAmiSsmParams"
    effect = "Allow"
    actions = [
      "ssm:GetParameter",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:ssm:*::parameter/aws/service/eks/optimized-ami/*",
    ]
  }

  statement {
    sid    = "AllowReadOwnRoleAndServiceLinkedRoles"
    effect = "Allow"
    actions = [
      "iam:GetRole",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/ci/gha-apply",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/*",
    ]
  }

  statement {
    sid    = "AllowServiceLinkedRolesForPlatform"
    effect = "Allow"
    actions = [
      "iam:CreateServiceLinkedRole",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/*",
    ]
    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values = [
        "autoscaling.amazonaws.com",
        "eks.amazonaws.com",
        "eks-nodegroup.amazonaws.com",
        "guardduty.amazonaws.com",
        "rds.amazonaws.com",
      ]
    }
  }

  statement {
    sid    = "DenyStaticIamUsersAndOrgUpgrade"
    effect = "Deny"
    actions = [
      "iam:CreateAccessKey",
      "iam:CreateLoginProfile",
      "iam:CreateUser",
      "organizations:*",
      "controltower:*",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "DenyBoundaryTampering"
    effect = "Deny"
    actions = [
      "iam:CreatePolicyVersion",
      "iam:DeletePolicy",
      "iam:DeletePolicyVersion",
      "iam:DeleteRolePermissionsBoundary",
      "iam:PutRolePermissionsBoundary",
      "iam:SetDefaultPolicyVersion",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/miniflux/miniflux-permissions-boundary",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/ci/*",
    ]
  }

  statement {
    sid    = "DenyCiRoleMutation"
    effect = "Deny"
    actions = [
      "iam:AttachRolePolicy",
      "iam:DeleteRole",
      "iam:DeleteRolePermissionsBoundary",
      "iam:DeleteRolePolicy",
      "iam:DetachRolePolicy",
      "iam:PutRolePermissionsBoundary",
      "iam:PutRolePolicy",
      "iam:UpdateAssumeRolePolicy",
      "iam:UpdateRole",
      "iam:UpdateRoleDescription",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/ci/*",
    ]
  }
}

resource "aws_iam_policy" "miniflux_permissions_boundary" {
  name        = "miniflux-permissions-boundary"
  path        = "/miniflux/"
  description = "Permissions boundary for Miniflux CI apply role and platform IAM roles (no IAM users, no AWS Organizations)."
  policy      = data.aws_iam_policy_document.miniflux_permissions_boundary.json
}

# --- gha-plan Trust Policy (authored AI-off; exact StringEquals on aud/sub) --

data "aws_iam_policy_document" "gha_plan_trust" {
  statement {
    sid    = "AllowghaPlanReadAccess"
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
      values = [
        "${local.github_oidc_sub_prefix}:pull_request",
        "${local.github_oidc_sub_prefix}:ref:refs/heads/main",
      ]
    }
  }
}

resource "aws_iam_role" "gha_plan" {
  name                 = "gha-plan"
  path                 = "/ci/"
  description          = "GitHub Actions OIDC role for read-only Terraform plans on pull requests."
  max_session_duration = 3600
  assume_role_policy   = data.aws_iam_policy_document.gha_plan_trust.json
}

resource "aws_iam_role_policy_attachment" "gha_plan_readonly" {
  role       = aws_iam_role.gha_plan.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/ReadOnlyAccess"
}

data "aws_iam_policy_document" "gha_plan_state_lock" {

  statement {
    sid       = "ReadTerraformState"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.tfstate.arn}/aws/*.tfstate"]
  }

  statement {
    sid    = "ManageNativeS3Lockfile"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = ["${aws_s3_bucket.tfstate.arn}/aws/*.tflock"]
  }

  statement {
    sid       = "ListStateBucketAwsPrefix"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.tfstate.arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["aws/*"]
    }
  }

  statement {
    sid     = "DenyBootstrapStateObjects"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      "${aws_s3_bucket.tfstate.arn}/bootstrap",
      "${aws_s3_bucket.tfstate.arn}/bootstrap/*",
    ]
  }

  statement {
    sid       = "DenyListBootstrapPrefix"
    effect    = "Deny"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.tfstate.arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["bootstrap", "bootstrap/*"]
    }
  }

}

resource "aws_iam_role_policy" "gha_plan_state_lock" {
  name   = "gha-plan-state-lock"
  role   = aws_iam_role.gha_plan.id
  policy = data.aws_iam_policy_document.gha_plan_state_lock.json
}

# --- gha-apply Trust Policy (authored AI-off; exact StringEquals on aud/sub) -

data "aws_iam_policy_document" "gha_apply_trust" {
  statement {
    sid    = "AllowghaApplyRoleTrustAccess"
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
      values = [
        "${local.github_oidc_sub_prefix}:environment:${var.github_apply_environment}",
        "${local.github_oidc_sub_prefix}:environment:dev-destroy",
      ]
    }
  }
}

resource "aws_iam_role" "gha_apply" {
  name                 = "gha-apply"
  path                 = "/ci/"
  description          = "GitHub Actions OIDC role for bounded Terraform apply in the dev environment (tightened 31 Dec via IAM Access Analyzer)."
  max_session_duration = 3600
  permissions_boundary = aws_iam_policy.miniflux_permissions_boundary.arn
  assume_role_policy   = data.aws_iam_policy_document.gha_apply_trust.json
}

# Broad-but-bounded temporary apply policy (documented in docs/security-exceptions.md,
# expires 2026-12-31 when tightened via IAM Access Analyzer from CloudTrail).
data "aws_iam_policy_document" "gha_apply_bounded" {
  # checkov:skip=CKV_AWS_107:Temporary Week 2 gha-apply policy; expires 2026-12-31 via IAM Access Analyzer (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_108:Temporary Week 2 gha-apply policy; expires 2026-12-31 via IAM Access Analyzer (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_109:IAM permissions restricted to /miniflux/* with PermissionsBoundary condition (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_110:IAM CreateRole/PassRole restricted to /miniflux/* with PermissionsBoundary condition (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_111:Temporary Week 2 gha-apply policy; expires 2026-12-31 via IAM Access Analyzer (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_356:Temporary Week 2 gha-apply policy; expires 2026-12-31 via IAM Access Analyzer (docs/security-exceptions.md)
  statement {
    sid    = "ManageTerraformStateAndLocks"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = [
      "${aws_s3_bucket.tfstate.arn}/aws/*",
    ]
  }

  statement {
    sid    = "GhaStateAndLocksAccess"
    effect = "Allow"
    actions = [
      "s3:ListBucket",
    ]
    resources = [
      aws_s3_bucket.tfstate.arn
    ]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["aws/*"]
    }
  }

  statement {
    sid    = "ManageWeek2AwsPlatformServices"
    effect = "Allow"
    actions = [
      "autoscaling:*",
      "cloudtrail:*",
      "ec2:*",
      "ecr:*",
      "eks:*",
      "elasticloadbalancing:*",
      "events:*",
      "guardduty:*",
      "kms:*",
      "logs:*",
      "rds:*",
      "secretsmanager:*",
      "sts:GetCallerIdentity",
      "tag:*",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "ManageScopedMinifluxRolesWithBoundary"
    effect = "Allow"
    actions = [
      "iam:AttachRolePolicy",
      "iam:CreateRole",
      "iam:DeleteRolePolicy",
      "iam:DetachRolePolicy",
      "iam:PutRolePolicy",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/miniflux/*",
    ]
    condition {
      test     = "StringEquals"
      variable = "iam:PermissionsBoundary"
      values   = [aws_iam_policy.miniflux_permissions_boundary.arn]
    }
  }

  statement {
    sid    = "ManageScopedMinifluxIamResources"
    effect = "Allow"
    actions = [
      "iam:CreatePolicy",
      "iam:CreatePolicyVersion",
      "iam:DeletePolicy",
      "iam:DeletePolicyVersion",
      "iam:DeleteRole",
      "iam:Get*",
      "iam:List*",
      "iam:PassRole",
      "iam:Tag*",
      "iam:Untag*",
      "iam:UpdateAssumeRolePolicy",
      "iam:UpdateRole",
      "iam:UpdateRoleDescription",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/miniflux/*",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/miniflux/*",
    ]
  }

  statement {
    sid    = "DenyCiRoleMutation"
    effect = "Deny"
    actions = [
      "iam:AttachRolePolicy",
      "iam:DeleteRole",
      "iam:DeleteRolePermissionsBoundary",
      "iam:DeleteRolePolicy",
      "iam:DetachRolePolicy",
      "iam:PutRolePermissionsBoundary",
      "iam:PutRolePolicy",
      "iam:UpdateAssumeRolePolicy",
      "iam:UpdateRole",
      "iam:UpdateRoleDescription",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/ci/*",
    ]
  }

  statement {
    sid    = "ReadAwsManagedEksAmiSsmParams"
    effect = "Allow"
    actions = [
      "ssm:GetParameter",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:ssm:*::parameter/aws/service/eks/optimized-ami/*",
    ]
  }

  statement {
    sid    = "AllowReadOwnRoleAndServiceLinkedRoles"
    effect = "Allow"
    actions = [
      "iam:GetRole",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/ci/gha-apply",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/*",
    ]
  }

  statement {
    sid    = "AllowPlatformServiceLinkedRoles"
    effect = "Allow"
    actions = [
      "iam:CreateServiceLinkedRole",
    ]
    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/*",
    ]
    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values = [
        "autoscaling.amazonaws.com",
        "eks.amazonaws.com",
        "eks-nodegroup.amazonaws.com",
        "guardduty.amazonaws.com",
        "rds.amazonaws.com",
      ]
    }
  }

  statement {
    sid     = "DenyBootstrapStateObjects"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      "${aws_s3_bucket.tfstate.arn}/bootstrap",
      "${aws_s3_bucket.tfstate.arn}/bootstrap/*",
    ]
  }

  statement {
    sid       = "DenyListBootstrapPrefix"
    effect    = "Deny"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.tfstate.arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["bootstrap", "bootstrap/*"]
    }
  }
}

resource "aws_iam_role_policy" "gha_apply_bounded" {
  name   = "gha-apply-bounded"
  role   = aws_iam_role.gha_apply.id
  policy = data.aws_iam_policy_document.gha_apply_bounded.json
}
