module "tags" {
  source = "../../../modules/tags"

  env        = var.env
  expires_on = var.expires_on
  extra_tags = {
    ManagedBy = "terraform"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = module.tags.tags
  }
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

# Lookup by exact ARN calls iam:GetPolicy (scoped to /miniflux/*) instead of
# iam:ListPolicies (which requires Resource: "*"), keeping /ci/gha-apply least-privilege.
data "aws_iam_policy" "miniflux_permissions_boundary" {
  arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/miniflux/miniflux-permissions-boundary"
}

data "aws_ecr_repository" "miniflux" {
  name = "miniflux"
}

module "network" {
  source = "../../../modules/aws-network"

  name_prefix              = "miniflux-${var.env}"
  cluster_name             = "miniflux-${var.env}"
  vpc_cidr                 = var.vpc_cidr
  availability_zones       = var.availability_zones
  enable_nat_gateway       = true
  enable_flow_logs         = true
  flow_log_retention_days  = 7
  permissions_boundary_arn = data.aws_iam_policy.miniflux_permissions_boundary.arn
  tags                     = module.tags.tags
}

module "eks" {
  source = "../../../modules/aws-eks"

  cluster_name                       = "miniflux-${var.env}"
  kubernetes_version                 = var.kubernetes_version
  vpc_id                             = module.network.vpc_id
  private_subnet_ids                 = module.network.private_subnet_ids
  endpoint_public_access_cidrs       = var.endpoint_public_access_cidrs
  admin_principal_arn                = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:user/${var.admin_iam_user_name}"
  permissions_boundary_arn           = data.aws_iam_policy.miniflux_permissions_boundary.arn
  node_instance_types                = ["c7i-flex.large"]
  node_min_size                      = 1
  node_max_size                      = 3
  node_desired_size                  = 2
  log_retention_days                 = 7
  pod_identity_smoke_test_bucket_arn = var.pod_identity_smoke_test_bucket_arn
  kyverno_ecr_repository_arn         = data.aws_ecr_repository.miniflux.arn
  tags                               = module.tags.tags

  kms_key_administrators = [
    "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/ci/gha-apply",
    "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:user/${var.admin_iam_user_name}",
  ]
}

module "postgres" {
  source = "../../../modules/aws-postgres"

  name_prefix                = "miniflux-${var.env}"
  vpc_id                     = module.network.vpc_id
  private_subnet_ids         = module.network.private_subnet_ids
  allowed_security_group_ids = [module.eks.node_security_group_id]
  max_allocated_storage      = 0
  backup_retention_period    = 1
  multi_az                   = false
  deletion_protection        = false
  skip_final_snapshot        = true
  tags                       = module.tags.tags
}
