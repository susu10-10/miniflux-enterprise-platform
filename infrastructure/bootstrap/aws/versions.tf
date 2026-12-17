terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Step 3a: Apply initially with local state to create the S3 state bucket.
  # Step 3b: Uncomment the backend block below and run:
  #   terraform init -migrate-state
  # Native S3 locking (use_lockfile = true) requires Terraform >= 1.10 and
  # replaces deprecated DynamoDB state locking.
  #
  backend "s3" {
    bucket       = "miniflux-ep-tfstate-susu10-10"
    key          = "bootstrap/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

module "tags" {
  source = "../../modules/tags"

  env        = "prod"
  expires_on = var.expires_on
  extra_tags = {
    Component = "bootstrap"
    ManagedBy = "terraform"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = module.tags.tags
  }
}
