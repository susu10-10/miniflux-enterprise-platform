# -----------------------------------------------------------------------------
# Private Amazon RDS PostgreSQL Module
#
# - Private subnets only (publicly_accessible = false)
# - Security group allows TCP 5432 strictly from allowed_security_group_ids
# - TLS enforced at DB engine level via parameter group (rds.force_ssl = 1)
# - Secrets-free Terraform via manage_master_user_password = true (RDS creates
#   and manages the master password directly inside AWS Secrets Manager)
# - Encrypted gp3 storage + 7-day automated backups (PITR ready)
# -----------------------------------------------------------------------------

resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-postgres-subnets"
  subnet_ids = var.private_subnet_ids

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-postgres-subnets"
  })
}

resource "aws_security_group" "this" {
  name        = "${var.name_prefix}-postgres-sg"
  description = "Allow PostgreSQL TCP 5432 strictly from approved cluster security groups."
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-postgres-sg"
  })
}

resource "aws_vpc_security_group_ingress_rule" "postgres" {
  count = length(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = var.allowed_security_group_ids[count.index]
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "Allow PostgreSQL from approved EKS worker node security group."

  tags = var.tags
}

resource "aws_db_parameter_group" "this" {
  name        = "${var.name_prefix}-postgres17"
  family      = "postgres17"
  description = "Enforce TLS connections (rds.force_ssl=1) for Miniflux PostgreSQL 17."

  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-postgres17"
  })
}

# FinOps exceptions (docs/security-exceptions.md): AWS-managed encryption key ($0), Performance Insights off in dev, and 1-day backup retention in dev (AWS Free Plan max).
# trivy:ignore:AVD-AWS-0077
# trivy:ignore:AVD-AWS-0133
resource "aws_db_instance" "this" {
  # checkov:skip=CKV_AWS_118:Enhanced Monitoring disabled in ephemeral dev to avoid CloudWatch metric costs (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_157:Multi-AZ is parameterized (false in ephemeral dev to halve hourly RDS cost; true in prod) (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_293:Deletion protection is parameterized (false in ephemeral dev for same-day teardown; true in prod) (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_353:Performance Insights disabled on db.t4g.micro dev instance (docs/security-exceptions.md)
  # checkov:skip=CKV_AWS_354:Performance Insights disabled on db.t4g.micro dev instance (docs/security-exceptions.md)
  # checkov:skip=CKV2_AWS_30:PostgreSQL audit/upgrade logs exported to CloudWatch via enabled_cloudwatch_logs_exports (docs/security-exceptions.md)
  identifier = "${var.name_prefix}-postgres"

  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  storage_type          = "gp3"
  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_encrypted     = true

  db_name                     = var.db_name
  username                    = var.master_username
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  parameter_group_name   = aws_db_parameter_group.this.name

  publicly_accessible                 = false
  multi_az                            = var.multi_az
  auto_minor_version_upgrade          = true
  iam_database_authentication_enabled = true

  backup_retention_period   = var.backup_retention_period
  copy_tags_to_snapshot     = true
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name_prefix}-postgres-final"

  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-postgres"
  })
}
