# AWS Bootstrap Stack (`infrastructure/bootstrap/aws`)

> **WARNING: Do not destroy this stack during normal cloud sessions.**
> This stack holds the Terraform S3 state bucket and the GitHub Actions OIDC roles. Only destroy it during the final AWS teardown on Mon 4 Jan, after migrating its state back to local and emptying all bucket versions.

## What This Stack Creates

1. **S3 Terraform State Bucket (`miniflux-ep-tfstate-susu10-10`):** Uses versioning, SSE-S3 (`AES256`) encryption, Block Public Access, `BucketOwnerEnforced`, a bucket policy that blocks non-TLS requests, and a lifecycle rule that clears old noncurrent versions after 30 days. State locking uses S3's native lockfile (`use_lockfile = true`), so there is no DynamoDB table.
2. **GitHub Actions OIDC Provider:** Trusts `https://token.actions.githubusercontent.com` with audience `sts.amazonaws.com`.
3. **IAM Roles and Permissions Boundary (`/ci/` for CI roles, `/miniflux/` for platform workload roles):**
   - `/ci/gha-plan`: Read-only access for PR plans, plus read access to `aws/*.tfstate` and lockfile access to `aws/*.tflock`. Explicitly denied from reading or listing `bootstrap/*`. Trusted only on `pull_request`.
   - `/ci/gha-apply`: Temporary Week 2 apply permissions capped by `miniflux-permissions-boundary`, which blocks IAM user creation, AWS Organizations/Control Tower, and any IAM changes under `/ci/*`. Any role changes under `/miniflux/*` also require the boundary. Trusted only on `environment:dev`, and will be tightened on 31 Dec using IAM Access Analyzer.

```mermaid
flowchart LR
    PR["GitHub PR (sub: ...:pull_request)"] --> OIDC["AWS IAM OIDC Provider"]
    DEV["GitHub environment: dev (approved)"] --> OIDC
    UNSC["Unscoped Workflow (sub: ...:refs/heads/main)"] -. "DENIED (Not authorized)" .-> OIDC

    OIDC --> PLAN["/ci/gha-plan (ReadOnly + /aws/* locks)"]
    OIDC --> APPLY["/ci/gha-apply (Bounded + Permissions Boundary)"]

    APPLY -. "DENIED (DenyCiRoleMutation)" .-> PLAN
    PLAN -- "Read / Lock aws/*" --> S3AWS["S3: aws/*.tfstate & .tflock"]
    APPLY -- "Read / Write aws/*" --> S3AWS
    PLAN -. "DENIED (explicit Deny)" .-> S3BOOT["S3: bootstrap/terraform.tfstate"]
    APPLY -. "DENIED (explicit Deny)" .-> S3BOOT
    ADMIN["Local IAM Admin"] -- "Bootstrap state only" --> S3BOOT
```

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
