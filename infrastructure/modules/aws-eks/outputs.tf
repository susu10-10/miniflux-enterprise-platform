output "cluster_name" {
  description = "Name of the EKS cluster."
  value       = module.eks.cluster_name
}

output "cluster_arn" {
  description = "ARN of the EKS cluster."
  value       = module.eks.cluster_arn
}

output "cluster_endpoint" {
  description = "Endpoint URL for the EKS Kubernetes API server."
  value       = module.eks.cluster_endpoint
}

output "cluster_version" {
  description = "Kubernetes server version of the EKS cluster."
  value       = module.eks.cluster_version
}

output "cluster_security_group_id" {
  description = "Security group ID created for the EKS control plane."
  value       = module.eks.cluster_security_group_id
}

output "cluster_primary_security_group_id" {
  description = "Cluster primary security group created by EKS."
  value       = module.eks.cluster_primary_security_group_id
}

output "node_security_group_id" {
  description = "Shared security group ID attached to the EKS worker nodes."
  value       = module.eks.node_security_group_id
}

output "kms_key_arn" {
  description = "ARN of the KMS CMK encrypting Kubernetes secrets in etcd."
  value       = module.eks.kms_key_arn
}

output "ebs_csi_role_arn" {
  description = "IAM role ARN bound to the aws-ebs-csi-driver add-on via EKS Pod Identity."
  value       = aws_iam_role.ebs_csi.arn
}

output "pod_identity_smoke_test_role_arn" {
  description = "IAM role ARN for SEC-009 Pod Identity smoke test, or null when disabled."
  value       = var.pod_identity_smoke_test_bucket_arn != null ? aws_iam_role.pod_identity_smoke_test[0].arn : null
}

output "kyverno_ecr_read_role_arn" {
  description = "IAM role ARN bound to Kyverno admission and background controllers for read-only ECR signature verification, or null when disabled."
  value       = var.kyverno_ecr_repository_arn != null ? aws_iam_role.kyverno_ecr_read[0].arn : null
}
