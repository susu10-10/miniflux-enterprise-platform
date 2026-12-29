# AWS-006: Private RDS PostgreSQL 17 with Secrets-Free Terraform

- **Experiment ID:** AWS-006
- **Objective:** To run Miniflux on a private Amazon RDS PostgreSQL 17 instance with encrypted storage, `rds.force_ssl = 1` configured in the DB parameter group, client-side TLS (`sslmode=require`), automated backups enabled, and no database password stored in Git or Terraform state.
- **Hypothesis:** Terraform creates a private `db.t4g.micro` PostgreSQL 17.12 instance with `manage_master_user_password = true`, leaves `password` as `null` in remote Terraform state, and lets Miniflux migrate and serve traffic over TLS (`sslmode=require`).
- **Environment:** AWS `us-east-1`, Terraform `1.15.8`, EKS `miniflux-dev` (`1.36`), RDS `miniflux-dev-postgres` (`17.12`, `db.t4g.micro`), CI apply run `52604562250`, date `2026-12-29`.
- **Test:**
  1. Applied `infrastructure/aws/envs/dev` through GitHub Actions (`52604562250`) using `/ci/gha-apply`.
  2. Checked the live RDS instance with `aws rds describe-db-instances --db-instance-identifier miniflux-dev-postgres`.
  3. Checked the remote Terraform state in S3 (`aws/dev/terraform.tfstate`) for any stored `"password"` value.
  4. Synced `miniflux-dev` via Argo CD against `kubernetes/overlays/aws-dev/` (with in-cluster Postgres removed and `rds-egress-netpol.yaml` allowing port `5432` to `10.10.16.0/20` and `10.10.32.0/20`).
- **Expected Result:** RDS comes up private and encrypted with an active RDS-managed Secrets Manager secret, Terraform state holds no password, and Miniflux completes migration and starts cleanly.
- **Actual Result (PASS):**
  - Live RDS metadata:
    ```json
    {
      "Id": "miniflux-dev-postgres",
      "Endpoint": "miniflux-dev-postgres.ckpeugk2c41w.us-east-1.rds.amazonaws.com",
      "Port": 5432,
      "Status": "available",
      "Engine": "17.12",
      "Class": "db.t4g.micro",
      "Encrypted": true,
      "Public": false,
      "BackupDays": 1,
      "SecretArn": "arn:aws:secretsmanager:us-east-1:<AWS_ACCOUNT_ID>:secret:rds!db-8a7decc3-a4a6-4e17-bfcd-e27df5a8b282-64rtwZ",
      "SecretStatus": "active",
      "SgId": "sg-07d412e0873bf3b36"
    }
    ```
  - Remote state check (`aws s3 cp s3://miniflux-ep-tfstate-susu10-10/aws/dev/terraform.tfstate - | grep -i '"password"'`):
    ```text
    "password": null,
    ```
  - Argo CD synced `miniflux-dev` to `Synced` / `Healthy` with no in-cluster Postgres pod:
    ```text
    job.batch/miniflux-migrate              Complete   1/1   6s
    pod/miniflux-scheduler-86b99bfb7b-l6ltb 1/1        Running
    pod/miniflux-web-7bc9f646b-wc4kv        1/1        Running
    pod/miniflux-web-7bc9f646b-wmrwc        1/1        Running
    ```
  - Both `miniflux-web` pods logged `{"level":"INFO","msg":"Starting HTTP server","listen_address":"0.0.0.0:8080"}` and handled `13,894` HTTP requests with `0` errors during `PERF-001` (`evidence/performance/PERF-001-eks-k6.json`).
  - Note on TLS scope: `rds.force_ssl = 1` is set in Terraform (`aws_db_parameter_group.this`) and attached to `miniflux-dev-postgres`, and the live runtime proof verified client-side TLS (`sslmode=require` in the ESO-rendered `DATABASE_URL`). Server-side `pg_stat_ssl` / `describe-db-parameters` verification was not dumped separately before teardown.
- **Analysis:** The first apply (`52598930695`) hit an AWS Free Account Plan limit when `backup_retention_period` was set to `7` (`FreeTierRestrictionError: The specified backup retention period exceeds the maximum available to free tier customers`). Lowering `dev` to `backup_retention_period = 1` and `max_allocated_storage = 0` (while keeping `7` days and `50 GiB` in `prod`) passed immediately while still keeping automated backups and PITR active.
- **Remediation:** Merged the `dev` Free Plan RDS setting in PR #84 and documented `AVD-AWS-0077` in `docs/security-exceptions.md`.
- **Retest:** 2026-12-29 (run `52604562250` passed and Miniflux ran against private RDS with `sslmode=require`).
