output "vpc_id" {
  description = "VPC ID."
  value       = module.network.vpc_id
}

output "vpc_cidr" {
  description = "VPC IPv4 CIDR block."
  value       = module.network.vpc_cidr
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = module.network.private_subnet_ids
}

output "private_subnet_cidrs" {
  description = "Private subnet CIDR blocks."
  value       = module.network.private_subnet_cidrs
}

output "nat_gateway_id" {
  description = "Single NAT Gateway ID."
  value       = module.network.nat_gateway_id
}

output "s3_endpoint_id" {
  description = "S3 Gateway VPC Endpoint ID."
  value       = module.network.s3_endpoint_id
}

output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS Kubernetes API server endpoint."
  value       = module.eks.cluster_endpoint
}

output "cluster_version" {
  description = "EKS Kubernetes version."
  value       = module.eks.cluster_version
}

output "ebs_csi_role_arn" {
  description = "Pod Identity IAM role ARN for aws-ebs-csi-driver."
  value       = module.eks.ebs_csi_role_arn
}

output "pod_identity_smoke_test_role_arn" {
  description = "Pod Identity IAM role ARN for SEC-009 smoke test."
  value       = module.eks.pod_identity_smoke_test_role_arn
}

output "kyverno_ecr_read_role_arn" {
  description = "Pod Identity IAM role ARN for Kyverno read-only ECR signature verification."
  value       = module.eks.kyverno_ecr_read_role_arn
}

output "db_instance_id" {
  description = "RDS PostgreSQL instance identifier."
  value       = module.postgres.db_instance_id
}

output "db_endpoint" {
  description = "RDS PostgreSQL endpoint (host:port)."
  value       = module.postgres.db_endpoint
}

output "db_address" {
  description = "RDS PostgreSQL hostname."
  value       = module.postgres.db_address
}

output "db_port" {
  description = "RDS PostgreSQL port."
  value       = module.postgres.db_port
}

output "db_name" {
  description = "RDS PostgreSQL database name."
  value       = module.postgres.db_name
}

output "db_master_user_secret_arn" {
  description = "ARN of the RDS-managed Secrets Manager secret (zero password in Terraform state)."
  value       = module.postgres.db_master_user_secret_arn
}

output "db_security_group_id" {
  description = "RDS PostgreSQL security group ID."
  value       = module.postgres.db_security_group_id
}

output "eso_secrets_read_role_arn" {
  description = "Pod Identity IAM role ARN bound to external-secrets/external-secrets for reading the RDS secret."
  value       = aws_iam_role.eso_secrets_read.arn
}
