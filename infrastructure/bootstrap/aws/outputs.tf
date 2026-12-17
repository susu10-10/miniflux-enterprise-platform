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
  description = "ARN of the GitHub Actions read-only plan role (trusted on pull_request)."
  value       = aws_iam_role.gha_plan.arn
}

output "gha_apply_role_arn" {
  description = "ARN of the GitHub Actions bounded apply role (trusted on environment:dev)."
  value       = aws_iam_role.gha_apply.arn
}

output "permissions_boundary_arn" {
  description = "ARN of the IAM permissions boundary enforced on gha-apply and /miniflux/* roles."
  value       = aws_iam_policy.miniflux_permissions_boundary.arn
}
