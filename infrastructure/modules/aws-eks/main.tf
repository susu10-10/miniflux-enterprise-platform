# -----------------------------------------------------------------------------
# EKS Cluster Wrapper Module (wraps terraform-aws-modules/eks/aws v21.30.2)
#
# - Standard-support Kubernetes version ($0.10/hr, never extended support)
# - Private endpoint + public endpoint restricted to operator /32 CIDR
# - API authentication mode (access entries only; no aws-auth ConfigMap)
# - VPC CNI with enableNetworkPolicy = true, CoreDNS, kube-proxy,
#   eks-pod-identity-agent, and aws-ebs-csi-driver (via Pod Identity)
# - All created IAM roles & policies placed under /miniflux/ with
#   permissions_boundary attached so /ci/gha-apply can manage them cleanly.
# -----------------------------------------------------------------------------

data "aws_partition" "current" {}

# --- Pod Identity IAM Role for AWS EBS CSI Driver (gp3 PVCs) -----------------

data "aws_iam_policy_document" "pod_identity_trust" {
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

resource "aws_iam_role" "ebs_csi" {
  name                 = "${var.cluster_name}-ebs-csi-driver"
  path                 = "/miniflux/"
  assume_role_policy   = data.aws_iam_policy_document.pod_identity_trust.json
  permissions_boundary = var.permissions_boundary_arn

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-ebs-csi-driver"
  })
}

resource "aws_iam_role_policy_attachment" "ebs_csi" {
  role       = aws_iam_role.ebs_csi.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

# --- Community EKS Module (Pinned Exact Version 21.30.2) ---------------------

# Documented exceptions (docs/security-exceptions.md):
# - AVD-AWS-0040: Public endpoint is explicitly restricted to operator /32 CIDR (never 0.0.0.0/0) to avoid paid bastion/VPN in ephemeral dev.
# - AVD-AWS-0104: Private worker nodes route outbound through NAT GW/S3 endpoint; pod-level egress is enforced by default-deny NetworkPolicies (vpc-cni enableNetworkPolicy=true).
# trivy:ignore:AVD-AWS-0040
# trivy:ignore:AVD-AWS-0104
module "eks" {
  # checkov:skip=CKV_AWS_39:Public endpoint is restricted to operator /32 CIDR (never 0.0.0.0/0); documented in docs/security-exceptions.md
  # checkov:skip=CKV_AWS_38:endpoint_public_access_cidrs is strictly validated to reject 0.0.0.0/0 (docs/security-exceptions.md)
  source = "git::https://github.com/terraform-aws-modules/terraform-aws-eks.git?ref=25c846a384bc66d16cc801d2f851431deb38de5d" # v21.30.2

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  # Explicitly pin STANDARD support so AWS never silently bills $0.60/hr extended support.
  upgrade_policy = {
    support_type = "STANDARD"
  }

  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnet_ids

  # Private endpoint for in-VPC node/pod traffic + operator /32 public endpoint.
  endpoint_private_access      = true
  endpoint_public_access       = true
  endpoint_public_access_cidrs = var.endpoint_public_access_cidrs

  # Access entries only (no legacy aws-auth ConfigMap) and explicit single admin.
  authentication_mode                      = "API"
  enable_cluster_creator_admin_permissions = false

  access_entries = {
    platform_admin = {
      principal_arn = var.admin_principal_arn

      policy_associations = {
        cluster_admin = {
          policy_arn = "arn:${data.aws_partition.current.partition}:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  # Use EKS Pod Identity instead of legacy IRSA OIDC provider.
  enable_irsa = false

  # Keep cluster IAM role and KMS encryption policy inside /miniflux/ with boundary.
  iam_role_path                 = "/miniflux/"
  iam_role_permissions_boundary = var.permissions_boundary_arn
  encryption_policy_path        = "/miniflux/"

  # Envelope encryption for Kubernetes Secrets in etcd (short 7-day deletion window).
  create_kms_key                  = true
  enable_kms_key_rotation         = true
  kms_key_deletion_window_in_days = 7

  # Why: each env passes a fixed admin list. Without one, the upstream module makes
  # whoever runs Terraform the only key admin, so every plan as /ci/gha-plan shows a
  # key-policy diff and a local apply flips the admin away from /ci/gha-apply
  # (AWS-008, issue #88). The empty default only keeps older callers working.
  kms_key_administrators = var.kms_key_administrators

  # Control-plane logs: api, audit, authenticator with short FinOps retention.
  enabled_log_types                      = ["api", "audit", "authenticator"]
  create_cloudwatch_log_group            = true
  cloudwatch_log_group_retention_in_days = var.log_retention_days

  # Core EKS Add-ons (VPC CNI network policy enforcement ON before nodes boot).
  addons = {
    vpc-cni = {
      before_compute = true
      most_recent    = true
      configuration_values = jsonencode({
        enableNetworkPolicy = "true"
      })
    }
    eks-pod-identity-agent = {
      before_compute = true
      most_recent    = true
    }
    kube-proxy = {
      before_compute = true
      most_recent    = true
    }
    coredns = {
      most_recent = true
    }
    aws-ebs-csi-driver = {
      most_recent                 = true
      preserve                    = false
      resolve_conflicts_on_create = "OVERWRITE"
      resolve_conflicts_on_update = "OVERWRITE"
      pod_identity_association = [
        {
          role_arn        = aws_iam_role.ebs_csi.arn
          service_account = "ebs-csi-controller-sa"
        }
      ]
    }
  }

  # Single Managed Node Group in private subnets (AL2023, IMDSv2 hop limit 1).
  eks_managed_node_groups = {
    general = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = var.node_instance_types
      min_size       = var.node_min_size
      max_size       = var.node_max_size
      desired_size   = var.node_desired_size
      subnet_ids     = var.private_subnet_ids

      iam_role_path                 = "/miniflux/"
      iam_role_permissions_boundary = var.permissions_boundary_arn

      # Require IMDSv2 and restrict hop limit to 1 so pods cannot query node IMDS.
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
      }

      tags = merge(var.tags, {
        NodeGroup = "general"
      })
    }
  }

  tags = var.tags
}

# --- Optional SEC-009 Pod Identity Smoke-Test Role (dev only) ----------------

resource "aws_iam_role" "pod_identity_smoke_test" {
  count = var.pod_identity_smoke_test_bucket_arn != null ? 1 : 0

  name                 = "${var.cluster_name}-pod-identity-smoke-test"
  path                 = "/miniflux/"
  assume_role_policy   = data.aws_iam_policy_document.pod_identity_trust.json
  permissions_boundary = var.permissions_boundary_arn

  tags = merge(var.tags, {
    Name    = "${var.cluster_name}-pod-identity-smoke-test"
    Purpose = "SEC-009-pod-identity-verification"
  })
}

data "aws_iam_policy_document" "pod_identity_smoke_test" {
  count = var.pod_identity_smoke_test_bucket_arn != null ? 1 : 0

  statement {
    sid       = "ListStateBucketOnly"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [var.pod_identity_smoke_test_bucket_arn]
  }
}

resource "aws_iam_role_policy" "pod_identity_smoke_test" {
  count = var.pod_identity_smoke_test_bucket_arn != null ? 1 : 0

  name   = "${var.cluster_name}-pod-identity-smoke-test-s3-list"
  role   = aws_iam_role.pod_identity_smoke_test[0].id
  policy = data.aws_iam_policy_document.pod_identity_smoke_test[0].json
}

resource "aws_eks_pod_identity_association" "smoke_test" {
  count = var.pod_identity_smoke_test_bucket_arn != null ? 1 : 0

  cluster_name    = module.eks.cluster_name
  namespace       = "miniflux"
  service_account = "pod-identity-smoke-test"
  role_arn        = aws_iam_role.pod_identity_smoke_test[0].arn

  tags = var.tags
}

# --- Kyverno Private ECR Read-Only Pod Identity (ImageValidatingPolicy) ------

resource "aws_iam_role" "kyverno_ecr_read" {
  count = var.kyverno_ecr_repository_arn != null ? 1 : 0

  name                 = "${var.cluster_name}-kyverno-ecr-read"
  path                 = "/miniflux/"
  assume_role_policy   = data.aws_iam_policy_document.pod_identity_trust.json
  permissions_boundary = var.permissions_boundary_arn

  tags = merge(var.tags, {
    Name    = "${var.cluster_name}-kyverno-ecr-read"
    Purpose = "kyverno-ecr-signature-verification"
  })
}

data "aws_iam_policy_document" "kyverno_ecr_read" {
  count = var.kyverno_ecr_repository_arn != null ? 1 : 0

  statement {
    sid       = "GetEcrAuthToken"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "ReadMinifluxEcrSignaturesOnly"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:DescribeImages",
      "ecr:GetDownloadUrlForLayer",
      "ecr:ListImages",
    ]
    resources = [var.kyverno_ecr_repository_arn]
  }
}

resource "aws_iam_role_policy" "kyverno_ecr_read" {
  count = var.kyverno_ecr_repository_arn != null ? 1 : 0

  name   = "${var.cluster_name}-kyverno-ecr-read"
  role   = aws_iam_role.kyverno_ecr_read[0].id
  policy = data.aws_iam_policy_document.kyverno_ecr_read[0].json
}

resource "aws_eks_pod_identity_association" "kyverno_ecr_read" {
  for_each = var.kyverno_ecr_repository_arn != null ? toset([
    "kyverno-admission-controller",
    "kyverno-background-controller",
  ]) : toset([])

  cluster_name    = module.eks.cluster_name
  namespace       = "kyverno"
  service_account = each.value
  role_arn        = aws_iam_role.kyverno_ecr_read[0].arn

  tags = var.tags
}
