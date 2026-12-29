variable "name_prefix" {
  description = "Prefix for RDS instance, subnet group, parameter group, and security group names (e.g. miniflux-dev)."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where the RDS security group is created."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs across at least two Availability Zones for the DB subnet group."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "private_subnet_ids must include at least two subnets in different Availability Zones."
  }
}

variable "allowed_security_group_ids" {
  description = "Security group IDs permitted to connect to PostgreSQL on TCP 5432 (e.g. EKS worker node security group)."
  type        = list(string)

  validation {
    condition     = length(var.allowed_security_group_ids) >= 1
    error_message = "allowed_security_group_ids must include at least one source security group."
  }
}

variable "engine_version" {
  description = "RDS PostgreSQL engine version."
  type        = string
  default     = "17.12"
}

variable "instance_class" {
  description = "RDS DB instance class (db.t4g.micro for dev FinOps)."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Initial gp3 storage size in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "allocated_storage must be at least 20 GiB for RDS PostgreSQL gp3."
  }
}

variable "max_allocated_storage" {
  description = "Upper autoscaling storage ceiling in GiB."
  type        = number
  default     = 50
}

variable "db_name" {
  description = "Initial database name created inside PostgreSQL."
  type        = string
  default     = "miniflux"
}

variable "master_username" {
  description = "Master database username (password is generated and rotated by AWS Secrets Manager)."
  type        = string
  default     = "miniflux"
}

variable "backup_retention_period" {
  description = "Automated backup retention period in days (enables point-in-time recovery)."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1 && var.backup_retention_period <= 35
    error_message = "backup_retention_period must be between 1 and 35 days."
  }
}

variable "multi_az" {
  description = "Deploy a synchronous standby replica in a second Availability Zone (false in dev, true in prod)."
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "Prevent accidental DB deletion (false in ephemeral dev, true in prod)."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy (true in ephemeral dev, false in prod)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Mandatory platform tags applied to all resources."
  type        = map(string)
}
