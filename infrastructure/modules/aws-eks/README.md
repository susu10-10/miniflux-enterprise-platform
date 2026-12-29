# AWS EKS Wrapper Module (`infrastructure/modules/aws-eks`)

Thin wrapper around `terraform-aws-modules/eks/aws` pinned to `21.30.2`. It enforces our platform defaults: AWS standard-support Kubernetes versions (`$0.10/hr`), private subnets, `/32`-restricted public API access, `API` authentication mode (access entries only), VPC CNI network policy enforcement, EKS Pod Identity, and `/miniflux/` IAM path + permissions boundary compliance.

## Architecture

```mermaid
flowchart TB
  Op["Operator /32 IP"] -->|"HTTPS 443 (restricted)"| API["EKS Control Plane (v1.36, API Auth)"]
  API -->|"etcd secrets"| KMS["KMS CMK (7d deletion, auto-rotate)"]
  API -->|"api, audit, authenticator"| CW["CloudWatch Logs (7d retention)"]

  subgraph Priv["Private Subnets (2 AZs, /20)"]
    NG["Managed Node Group (AL2023, 2x c7i-flex.large, IMDSv2 hop=1)"]
    CNI["vpc-cni (enableNetworkPolicy=true)"]
    PIA["eks-pod-identity-agent"]
    EBS["aws-ebs-csi-driver (gp3)"]
    NG --- CNI
    NG --- PIA
    NG --- EBS
  end

  API --- NG
  PIA -->|"sts:AssumeRole + TagSession"| IAM["IAM Roles under /miniflux/* + Permissions Boundary"]
```

## Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `cluster_name` | `string` | required | EKS cluster name (`^[a-z0-9-]+$`). |
| `kubernetes_version` | `string` | `"1.36"` | Standard-support EKS Kubernetes version (`1.35`, `1.36`, `1.37`). |
| `vpc_id` | `string` | required | VPC ID from `modules/aws-network`. |
| `private_subnet_ids` | `list(string)` | required | At least 2 distinct private subnet IDs across 2 AZs. |
| `endpoint_public_access_cidrs` | `list(string)` | required | Operator `/32` or a narrow ISP CGNAT block (`/22` to `/32`) allowed to reach the public API endpoint (rejects `0.0.0.0/0`). |
| `admin_principal_arn` | `string` | required | IAM user or role ARN granted `AmazonEKSClusterAdminPolicy` via access entry. |
| `permissions_boundary_arn` | `string` | `null` | Permissions boundary ARN attached to all created IAM roles under `/miniflux/`. |
| `node_instance_types` | `list(string)` | `["c7i-flex.large"]` | EC2 instance types for the general managed node group (`c7i-flex.large` is AWS Free Plan eligible: 2 vCPU, 4 GiB RAM, 29 max pods/node). |
| `node_min_size` | `number` | `1` | Minimum worker node count. |
| `node_max_size` | `number` | `3` | Maximum worker node count. |
| `node_desired_size` | `number` | `2` | Desired worker node count. |
| `log_retention_days` | `number` | `7` | Control-plane CloudWatch log retention in days (`1, 3, 5, 7, 14, 30`). |
| `pod_identity_smoke_test_bucket_arn` | `string` | `null` | Optional S3 bucket ARN for `SEC-009` Pod Identity `s3:ListBucket` test (set in `dev` only). |
| `kyverno_ecr_repository_arn` | `string` | `null` | Optional private ECR repo ARN granted read-only Pod Identity access for Kyverno `ImageValidatingPolicy`. |
| `kms_key_administrators` | `list(string)` | `[]` | IAM ARNs that administer the cluster KMS key. Each env sets `/ci/gha-apply` and the admin user so the key policy doesn't change with whoever runs Terraform. Left empty, the upstream module falls back to the caller. |
| `tags` | `map(string)` | required | Mandatory cost and ownership tags. |

## Outputs

| Name | Description |
| --- | --- |
| `cluster_name` | EKS cluster name. |
| `cluster_arn` | EKS cluster ARN. |
| `cluster_endpoint` | Kubernetes API server endpoint URL. |
| `cluster_version` | Running Kubernetes version. |
| `cluster_security_group_id` | Control-plane security group ID. |
| `cluster_primary_security_group_id` | EKS-created primary security group ID. |
| `node_security_group_id` | Shared worker-node security group ID. |
| `kms_key_arn` | KMS CMK ARN encrypting Kubernetes secrets. |
| `ebs_csi_role_arn` | Pod Identity IAM role ARN for `aws-ebs-csi-driver`. |
| `pod_identity_smoke_test_role_arn` | Pod Identity IAM role ARN for `SEC-009`, or `null`. |
| `kyverno_ecr_read_role_arn` | Pod Identity IAM role ARN for Kyverno ECR read-only verification, or `null`. |
