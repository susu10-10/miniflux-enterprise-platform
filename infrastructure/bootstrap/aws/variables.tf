variable "aws_region" {
  description = "Primary AWS region for bootstrap and platform resources."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name for Terraform remote state (must not contain AWS account ID)."
  type        = string
  default     = "miniflux-ep-tfstate-susu10-10"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.state_bucket_name))
    error_message = "state_bucket_name must be 3-63 lowercase letters, digits, or hyphens."
  }
}

variable "github_org" {
  description = "GitHub owner/organization allowed to authenticate via OIDC."
  type        = string
  default     = "susu10-10"
}

variable "github_repo" {
  description = "GitHub repository name allowed to authenticate via OIDC."
  type        = string
  default     = "miniflux-enterprise-platform"
}

variable "github_apply_environment" {
  description = "GitHub Actions Environment required to assume the gha-apply role."
  type        = string
  default     = "dev"
}

variable "expires_on" {
  description = "Mandatory teardown date in YYYY-MM-DD format per docs/cost-policy.md (AWS credit ends 2027-01-06)."
  type        = string
  default     = "2027-01-04"

  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-\\d{2}$", var.expires_on))
    error_message = "expires_on must use YYYY-MM-DD format."
  }
}
