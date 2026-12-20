# AWS-003: Dev VPC Module Apply, Live Verification, and Clean Destroy

- **Experiment ID:** AWS-003
- **Objective:** To prove the reusable `infrastructure/modules/aws-network` module creates the full `dev` VPC cleanly (2 AZs, `/24` public and `/20` private subnets, single NAT Gateway, free S3 Gateway Endpoint, locked default SG, and 7-day CloudWatch Flow Logs under `/miniflux/` with the permissions boundary), and tears down to zero billable leftovers.
- **Hypothesis:** `terraform apply` creates all 20 resources with no errors, AWS CLI confirms the VPC, NAT Gateway, and S3 Gateway Endpoint are `available`, and `terraform apply destroy.tfplan` removes all 20 resources leaving 0 NAT Gateways, 0 Elastic IPs, and 0 Miniflux VPCs.
- **Environment:** AWS (`us-east-1`), Terraform `v1.15.8`, AWS provider `v6.75.0`, remote S3 backend (`aws/dev/terraform.tfstate` with `use_lockfile = true`), branch `feat/aws-vpc`, date `2026-12-20`.
- **Test:**
  1. Ran `terraform init`, `terraform plan -out=tfplan`, and `terraform apply tfplan` in `infrastructure/aws/envs/dev/`.
  2. Verified the live resources directly via `aws ec2 describe-vpcs`, `aws ec2 describe-nat-gateways`, and `aws ec2 describe-vpc-endpoints`.
  3. Inspected route tables in the AWS Console (confirmed public/private subnets bound to explicit route tables and the VPC main route table left unassociated with `local`-only routing).
  4. Ran `terraform plan -destroy -out=destroy.tfplan`, `terraform apply destroy.tfplan`, swept for leftovers, and deleted local `*.tfplan` files.
- **Expected Result:** `20 added, 0 changed, 0 destroyed`, live CLI checks return `available`, then `0 added, 0 changed, 20 destroyed` with empty leftover checks.
- **Actual Result (PASS):**
  - **Apply:** `Apply complete! Resources: 20 added, 0 changed, 0 destroyed.`
  - **Outputs (redacted account):**
    - `vpc_id`: `vpc-0c19b1176d52d6be2` (`10.10.0.0/16`)
    - `public_subnet_ids`: `["subnet-0ade7c5b84fe6add2", "subnet-0063ba46f3d20ed2a"]` (`10.10.0.0/24`, `10.10.1.0/24`)
    - `private_subnet_ids`: `["subnet-0322e453d34873e10", "subnet-0410de55d61a0cb75"]` (`10.10.16.0/20`, `10.10.32.0/20`)
    - `nat_gateway_id`: `nat-081a68623ff0d66bd` (in `subnet-0ade7c5b84fe6add2`, state `available`)
    - `s3_endpoint_id`: `vpce-0e41fa9d88b856208` (`com.amazonaws.us-east-1.s3`, type `Gateway`, state `available`)
  - **Destroy:** `Apply complete! Resources: 0 added, 0 changed, 20 destroyed.`
  - **Post-Destroy Sweep (all empty):**
    - `aws ec2 describe-nat-gateways --filter Name=state,Values=pending,available` -> `0` results
    - `aws ec2 describe-addresses` -> `0` results
    - `aws ec2 describe-vpcs --filters Name=tag:Project,Values=miniflux-platform` -> `0` results
  - **Estimated Session Cost:** ~$0.16 (single NAT Gateway ~$0.045/hr + EIP ~$0.005/hr for ~3.1 hours; S3 Gateway Endpoint $0).
- **Analysis:** Auditing `dev/main.tf` against `/ci/gha-apply` before the run caught that `data "aws_iam_policy"` using `name` + `path_prefix` calls `iam:ListPolicies` (which requires `Resource: "*"`). Switching the lookup to exact `arn` via `data.aws_caller_identity` and `data.aws_partition` uses scoped `iam:GetPolicy` under `policy/miniflux/*` instead, keeping `/ci/gha-apply` least-privilege.
- **Remediation:** Updated `envs/{dev,staging,prod}/main.tf` to use ARN-based policy lookup; moved Role ARNs in AWS workflows to GitHub Secrets (`secrets.AWS_PLAN_ROLE_ARN`, `secrets.AWS_APPLY_ROLE_ARN`) so the 12-digit account ID stays masked in public Actions logs.
- **Retest:** 2026-12-20 — `terraform validate` (all 4 directories), `trivy config` (0 HIGH/CRITICAL across 10 targets), `pre-commit` (Betterleaks), and live `dev` apply/destroy all passed.
