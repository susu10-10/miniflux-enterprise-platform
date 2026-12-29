output "state_bucket_name" {
  description = "Name of the S3 bucket storing Terraform remote state and native .tflock files."
  value       = aws_s3_bucket.tfstate.bucket
}

output "state_bucket_arn" {
  description = "ARN of the Terraform remote state S3 bucket."
  value       = aws_s3_bucket.tfstate.arn
}

output "oidc_provider_arn" {
  description = "ARN of the GitHub Actions IAM OIDC identity provider."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "gha_plan_role_arn" {
  description = "ARN of the GitHub Actions read-only plan role (trusted on pull_request and refs/heads/main for scheduled drift checks)."
  value       = aws_iam_role.gha_plan.arn
}

output "gha_apply_role_arn" {
  description = "ARN of the GitHub Actions bounded apply role (trusted on environment:dev and main-only environment:dev-destroy)."
  value       = aws_iam_role.gha_apply.arn
}

output "permissions_boundary_arn" {
  description = "ARN of the IAM permissions boundary enforced on gha-apply and /miniflux/* roles."
  value       = aws_iam_policy.miniflux_permissions_boundary.arn
}

output "ecr_repository_url" {
  description = "URL of the private Amazon ECR repository for Miniflux images."
  value       = aws_ecr_repository.miniflux.repository_url
}

output "ecr_repository_arn" {
  description = "ARN of the private Amazon ECR repository for Miniflux images."
  value       = aws_ecr_repository.miniflux.arn
}

output "gha_ecr_push_role_arn" {
  description = "ARN of the GitHub Actions OIDC role permitted to push/sign Miniflux images from refs/heads/main only."
  value       = aws_iam_role.gha_ecr_push.arn
}

output "cloudtrail_name" {
  description = "Name of the multi-region CloudTrail management-events trail."
  value       = aws_cloudtrail.management.name
}

output "cloudtrail_arn" {
  description = "ARN of the multi-region CloudTrail management-events trail."
  value       = aws_cloudtrail.management.arn
}

output "cloudtrail_bucket_name" {
  description = "S3 bucket storing CloudTrail management-event logs."
  value       = aws_s3_bucket.cloudtrail.bucket
}
