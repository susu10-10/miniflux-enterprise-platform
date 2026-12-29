output "db_instance_id" {
  description = "RDS DB instance identifier."
  value       = aws_db_instance.this.id
}

output "db_instance_arn" {
  description = "ARN of the RDS DB instance."
  value       = aws_db_instance.this.arn
}

output "db_endpoint" {
  description = "Connection endpoint in address:port format."
  value       = aws_db_instance.this.endpoint
}

output "db_address" {
  description = "Hostname of the RDS PostgreSQL instance."
  value       = aws_db_instance.this.address
}

output "db_port" {
  description = "Port on which PostgreSQL accepts connections."
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Database name created on the RDS instance."
  value       = aws_db_instance.this.db_name
}

output "db_master_user_secret_arn" {
  description = "ARN of the AWS Secrets Manager secret managed directly by RDS (zero password in Terraform state)."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}

output "db_security_group_id" {
  description = "Security group ID attached to the RDS PostgreSQL instance."
  value       = aws_security_group.this.id
}
