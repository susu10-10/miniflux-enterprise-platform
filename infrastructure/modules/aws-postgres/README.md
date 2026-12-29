# AWS PostgreSQL Module (`infrastructure/modules/aws-postgres`)

Reusable private Amazon RDS PostgreSQL 17 module with zero secrets in Git or Terraform state.

## Security & FinOps Defaults
- **Private only:** Deployed into private VPC subnets (`publicly_accessible = false`) with a dedicated security group accepting TCP `5432` strictly from `allowed_security_group_ids`.
- **TLS enforced:** Custom `postgres17` parameter group sets `rds.force_ssl = 1`.
- **Secrets-free Terraform:** Uses `manage_master_user_password = true` so RDS generates and rotates the master password directly in AWS Secrets Manager (`db_master_user_secret_arn`).
- **Encrypted & PITR-ready:** Encrypted `gp3` storage (`storage_encrypted = true`), 7-day automated backups (`backup_retention_period = 7`), `copy_tags_to_snapshot = true`, CloudWatch `postgresql`/`upgrade` log exports.
- **Environment-aware:** `multi_az`, `deletion_protection`, and `skip_final_snapshot` default to FinOps-friendly `dev` values and are hardened to `true`/`true`/`false` in `prod`.

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Resource name prefix (e.g. `miniflux-dev`) |
| `vpc_id` | `string` | — | Target VPC ID |
| `private_subnet_ids` | `list(string)` | — | Private subnets across >= 2 AZs |
| `allowed_security_group_ids` | `list(string)` | — | Source security groups allowed on TCP `5432` |
| `engine_version` | `string` | `"17.12"` | RDS PostgreSQL version |
| `instance_class` | `string` | `"db.t4g.micro"` | RDS instance class |
| `allocated_storage` | `number` | `20` | Initial `gp3` storage in GiB |
| `max_allocated_storage` | `number` | `50` | Max autoscaled storage in GiB |
| `db_name` | `string` | `"miniflux"` | Database name |
| `master_username` | `string` | `"miniflux"` | Master username |
| `backup_retention_period` | `number` | `7` | Automated backup retention in days |
| `multi_az` | `bool` | `false` | Synchronous Multi-AZ standby |
| `deletion_protection` | `bool` | `false` | Block accidental DB deletion |
| `skip_final_snapshot` | `bool` | `true` | Skip final snapshot on destroy |
| `tags` | `map(string)` | — | Mandatory platform tags |

## Outputs

| Name | Description |
| :--- | :--- |
| `db_instance_id` | RDS instance identifier |
| `db_instance_arn` | RDS instance ARN |
| `db_endpoint` | `host:port` connection endpoint |
| `db_address` | RDS hostname |
| `db_port` | RDS TCP port (`5432`) |
| `db_name` | Database name |
| `db_master_user_secret_arn` | RDS-managed AWS Secrets Manager secret ARN |
| `db_security_group_id` | RDS security group ID |
