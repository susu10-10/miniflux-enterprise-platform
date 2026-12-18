# AWS Bootstrap Stack (`infrastructure/bootstrap/aws`)

> **WARNING — NEVER DESTROY during normal cloud sessions.**
> This stack owns the Terraform remote state S3 bucket and GitHub Actions OIDC roles. Destroy it only during the final AWS teardown (Mon 4 Jan) after migrating state back to local and emptying bucket versions.

## What This Stack Creates

1. **S3 Terraform State Bucket (`miniflux-ep-tfstate-susu10-10`):** Versioning enabled, SSE-S3 (`AES256`) encryption, Block Public Access on, BucketOwnerEnforced, deny-non-TLS bucket policy, and 30-day noncurrent version expiry. Native S3 locking (`use_lockfile = true`) removes the need for DynamoDB.
2. **GitHub Actions OIDC Provider:** Trusts `https://token.actions.githubusercontent.com` (`aud = sts.amazonaws.com`).
3. **IAM Roles & Permissions Boundary (`/ci/` for CI roles; `/miniflux/` for platform workload roles):**
   - `gha-plan` (`/ci/gha-plan`): ReadOnly + S3 `/aws/*` state read + `.tflock` lockfile access + explicit `Deny` on `bootstrap/*` (scoped to `pull_request`).
   - `gha-apply` (`/ci/gha-apply`): Bounded Week 2 apply permissions with `miniflux-permissions-boundary` blocking IAM user creation, AWS Organizations/Control Tower, and all `/ci/*` IAM writes, plus mandatory `iam:PermissionsBoundary` enforcement on all `/miniflux/*` role-policy mutations (scoped to `environment:dev`, tightened on 31 Dec via IAM Access Analyzer).

## Inputs

| Name | Description | Default |
| --- | --- | --- |
| `aws_region` | Primary AWS region | `us-east-1` |
| `state_bucket_name` | Globally unique S3 bucket name (no account ID) | `miniflux-ep-tfstate-susu10-10` |
| `github_org` | GitHub owner/org for OIDC `sub` | `susu10-10` |
| `github_org_id` | Immutable numeric GitHub owner ID for OIDC `sub` | `75139663` |
| `github_repo` | GitHub repo name for OIDC `sub` | `miniflux-enterprise-platform` |
| `github_repo_id` | Immutable numeric GitHub repo ID for OIDC `sub` | `1484909880` |
| `github_apply_environment` | GitHub Environment for `gha-apply` | `dev` |
| `expires_on` | Mandatory `ExpiresOn` tag (`YYYY-MM-DD`) | `2027-01-04` |

## Outputs

| Name | Description |
| --- | --- |
| `state_bucket_name` | Remote state bucket name |
| `state_bucket_arn` | Remote state bucket ARN |
| `oidc_provider_arn` | GitHub Actions OIDC provider ARN |
| `gha_plan_role_arn` | `gha-plan` IAM role ARN |
| `gha_apply_role_arn` | `gha-apply` IAM role ARN |
| `permissions_boundary_arn` | Miniflux IAM permissions boundary ARN |

## Bootstrap & State Migration Procedure

```bash
cd infrastructure/bootstrap/aws
aws sts get-caller-identity          # Confirm IAM admin user (never root)
terraform init
terraform plan -out=tfplan           # Read every resource before applying
terraform apply tfplan

# Uncomment the backend "s3" block in versions.tf, then migrate state into S3:
terraform init -migrate-state
rm -f terraform.tfstate terraform.tfstate.backup tfplan
```
