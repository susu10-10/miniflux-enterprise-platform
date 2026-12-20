# AWS Network Module (`infrastructure/modules/aws-network`)

Builds a 2-AZ VPC for Miniflux on AWS with public and private subnets, one NAT Gateway (dev cost trade-off), a free S3 Gateway Endpoint so ECR image pulls skip NAT data fees, a locked-down default security group, and 7-day VPC Flow Logs.

```mermaid
flowchart TB
    IGW["Internet Gateway"]
    S3EP["S3 Gateway Endpoint ($0, ECR pulls)"]

    subgraph VPC["VPC (/16, DNS hostnames on, default SG locked)"]
        subgraph AZ1["Availability Zone 1 (us-east-1a)"]
            PUB1["Public Subnet (/24) - NAT Gateway + EIP"]
            PRIV1["Private Subnet (/20) - EKS Nodes + RDS"]
        end
        subgraph AZ2["Availability Zone 2 (us-east-1b)"]
            PUB2["Public Subnet (/24) - ALB ready"]
            PRIV2["Private Subnet (/20) - EKS Nodes + RDS"]
        end
    end

    IGW --- PUB1
    IGW --- PUB2
    PRIV1 -- "0.0.0.0/0 egress" --> PUB1
    PRIV2 -- "0.0.0.0/0 egress" --> PUB1
    PRIV1 -- "S3 traffic (free)" --> S3EP
    PRIV2 -- "S3 traffic (free)" --> S3EP
```

## Inputs

| Name | Description | Type | Default |
| --- | --- | --- | --- |
| `name_prefix` | Resource name prefix (for example `miniflux-dev`) | `string` | required |
| `cluster_name` | EKS cluster name for subnet discovery tags | `string` | required |
| `vpc_cidr` | Valid IPv4 `/16` CIDR block | `string` | required |
| `availability_zones` | Exactly 2 distinct AZs | `list(string)` | required |
| `enable_nat_gateway` | Create 1 NAT Gateway in AZ 1 | `bool` | `true` |
| `enable_flow_logs` | Send VPC Flow Logs to CloudWatch Logs | `bool` | `true` |
| `flow_log_retention_days` | Flow Log retention in days | `number` | `7` |
| `permissions_boundary_arn` | IAM permissions boundary ARN for the Flow Logs role | `string` | `null` |
| `tags` | Mandatory tag map from `infrastructure/modules/tags` | `map(string)` | required |

## Outputs

| Name | Description |
| --- | --- |
| `vpc_id` | VPC ID |
| `vpc_cidr` | VPC IPv4 CIDR block |
| `public_subnet_ids` | List of public subnet IDs |
| `private_subnet_ids` | List of private subnet IDs |
| `private_subnet_cidrs` | List of private subnet CIDRs (for RDS egress rules) |
| `nat_gateway_id` | NAT Gateway ID (or `null`) |
| `s3_endpoint_id` | S3 Gateway VPC Endpoint ID |
