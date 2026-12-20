variable "name_prefix" {
  type        = string
  description = "A prefix to be used for naming resources"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.name_prefix))
    error_message = "name prefix must be only lowercase letters, digits, hyphens"
  }
}


variable "cluster_name" {
  type        = string
  description = "The name of the cluster"
}


variable "vpc_cidr" {
  type        = string
  description = "The CIDR block for the VPC"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "no valid cidr host found"
  }

  validation {
    condition     = endswith(var.vpc_cidr, "/16")
    error_message = "Vpc cidr must end with /16"
  }
}


variable "availability_zones" {
  type        = list(string)
  description = "The availability zones to use for the VPC"

  validation {
    condition     = length(var.availability_zones) == 2 && length(distinct(var.availability_zones)) == 2
    error_message = "Exactly 2 distinct availability zones must be specified"
  }
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Whether to enable the NAT gateway"
  default     = true
}

variable "enable_flow_logs" {
  type        = bool
  description = "Whether to enable flow logs"
  default     = true
}

variable "flow_log_retention_days" {
  type        = number
  description = "The number of days to retain flow logs"
  default     = 7

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30], var.flow_log_retention_days)
    error_message = "Flow log retention days must be one of [1, 3, 5, 7, 14, 30]"
  }
}

variable "permissions_boundary_arn" {
  type        = string
  description = "The ARN of the permissions boundary to use"
  default     = null
}

variable "tags" {
  type        = map(string)
  description = "The tags to apply to the resources"
}
