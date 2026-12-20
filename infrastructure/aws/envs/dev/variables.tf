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
