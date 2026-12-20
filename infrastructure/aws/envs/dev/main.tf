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
