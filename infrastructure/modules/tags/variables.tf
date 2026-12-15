variable "project" {
  description = "Platform project tag value matching docs/cost-policy.md."
  type        = string
  default     = "miniflux-platform"
}

variable "owner" {
  description = "Resource owner tag value matching docs/cost-policy.md."
  type        = string
  default     = "success"
}

variable "env" {
  description = "Deployment environment (dev, staging, or prod)."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod."
  }
}

variable "expires_on" {
  description = "Mandatory teardown date in YYYY-MM-DD format per docs/cost-policy.md."
  type        = string

  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-\\d{2}$", var.expires_on))
    error_message = "expires_on must use YYYY-MM-DD format."
  }
}

variable "extra_tags" {
  description = "Optional additional tags merged with mandatory platform tags."
  type        = map(string)
  default     = {}
}
