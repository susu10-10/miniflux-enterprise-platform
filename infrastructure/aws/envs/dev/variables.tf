variable "aws_region" {
  description = "AWS region for this environment."
  type        = string
  default     = "us-east-1"
}

variable "env" {
  description = "Environment name (dev, staging, or prod)."
  type        = string
}

variable "vpc_cidr" {
  description = "Non-overlapping IPv4 /16 CIDR block for this environment."
  type        = string
}

variable "availability_zones" {
  description = "Two Availability Zones for public and private subnets."
  type        = list(string)
}

variable "expires_on" {
  description = "Mandatory teardown date in YYYY-MM-DD format per docs/cost-policy.md."
  type        = string
}

variable "kubernetes_version" {
  description = "EKS Kubernetes minor version on AWS standard support ($0.10/hr)."
  type        = string
  default     = "1.36"
}

variable "endpoint_public_access_cidrs" {
  description = "Operator /32 CIDR blocks allowed to reach the EKS public API endpoint (never 0.0.0.0/0)."
  type        = list(string)
}

variable "admin_iam_user_name" {
  description = "IAM user name granted EKS cluster-admin access entry."
  type        = string
  default     = "sulinger"
}

variable "pod_identity_smoke_test_bucket_arn" {
  description = "Optional S3 bucket ARN for SEC-009 Pod Identity s3:ListBucket verification."
  type        = string
  default     = null
}
