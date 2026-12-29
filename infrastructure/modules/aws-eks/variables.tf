variable "cluster_name" {
  description = "Name of the EKS cluster (lowercase letters, digits, and hyphens)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.cluster_name))
    error_message = "cluster_name must contain only lowercase letters, digits, and hyphens."
  }
}

variable "kubernetes_version" {
  description = "EKS Kubernetes minor version on AWS standard support ($0.10/hr; never extended support $0.60/hr)."
  type        = string
  default     = "1.36"

  validation {
    condition     = contains(["1.35", "1.36", "1.37"], var.kubernetes_version)
    error_message = "kubernetes_version must be an AWS EKS standard-support version (1.35, 1.36, or 1.37) to avoid $0.60/hr extended support."
  }
}

variable "vpc_id" {
  description = "ID of the VPC from infrastructure/modules/aws-network."
  type        = string
}

variable "private_subnet_ids" {
  description = "Two private subnet IDs across two Availability Zones for the EKS control plane and worker nodes."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2 && length(distinct(var.private_subnet_ids)) == length(var.private_subnet_ids)
    error_message = "At least 2 distinct private subnet IDs are required."
  }
}

variable "endpoint_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public EKS API endpoint (operator /32 or narrow ISP CGNAT block /22-/32; never 0.0.0.0/0)."
  type        = list(string)

  validation {
    condition     = length(var.endpoint_public_access_cidrs) > 0 && !contains(var.endpoint_public_access_cidrs, "0.0.0.0/0")
    error_message = "endpoint_public_access_cidrs must contain at least one CIDR and must never include 0.0.0.0/0."
  }

  validation {
    condition     = alltrue([for cidr in var.endpoint_public_access_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Every entry in endpoint_public_access_cidrs must be a valid IPv4 CIDR block."
  }

  # Why /22-/32: rejects wide ranges like 0.0.0.0/1 or /16 while still letting a
  # single operator behind a rotating ISP CGNAT pool (e.g. /22) stay connected
  # without exposing the EKS API to the internet.
  validation {
    condition     = alltrue([for cidr in var.endpoint_public_access_cidrs : try(tonumber(split("/", cidr)[1]) >= 22, false)])
    error_message = "Every entry in endpoint_public_access_cidrs must be a narrow operator CIDR (/22 through /32)."
  }
}

variable "admin_principal_arn" {
  description = "IAM principal ARN granted EKS Cluster Admin via API access entry (no aws-auth ConfigMap)."
  type        = string

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:(user|role)/", var.admin_principal_arn))
    error_message = "admin_principal_arn must be a valid AWS IAM user or role ARN."
  }
}

variable "kms_key_administrators" {
  description = "IAM principal ARNs that administer the cluster KMS key. Empty falls back to the caller, which makes the key policy change with whoever runs Terraform."
  type        = list(string)
  default     = []
}

variable "permissions_boundary_arn" {
  description = "IAM permissions boundary ARN attached to all EKS cluster, node, and Pod Identity IAM roles under /miniflux/."
  type        = string
  default     = null
}

variable "node_instance_types" {
  description = "EC2 instance types for the general managed node group (must be Free-Plan eligible on AWS Free accounts, e.g. c7i-flex.large)."
  type        = list(string)
  default     = ["c7i-flex.large"]
}

variable "node_min_size" {
  description = "Minimum number of worker nodes in the managed node group."
  type        = number
  default     = 1
}

variable "node_max_size" {
  description = "Maximum number of worker nodes in the managed node group."
  type        = number
  default     = 3
}

variable "node_desired_size" {
  description = "Desired number of worker nodes in the managed node group."
  type        = number
  default     = 2
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention in days for EKS control-plane logs."
  type        = number
  default     = 7

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30], var.log_retention_days)
    error_message = "log_retention_days must be one of [1, 3, 5, 7, 14, 30]."
  }
}

variable "pod_identity_smoke_test_bucket_arn" {
  description = "Optional S3 bucket ARN for SEC-009 Pod Identity least-privilege s3:ListBucket smoke test (null disables creation)."
  type        = string
  default     = null
}

variable "kyverno_ecr_repository_arn" {
  description = "Optional private ECR repository ARN granted read-only Pod Identity access for Kyverno signature/attestation verification."
  type        = string
  default     = null
}

variable "tags" {
  description = "Mandatory cost and ownership tags applied to all resources."
  type        = map(string)
}
