# ADR-007: Multi-Environment Terraform and Kubernetes Strategy Under a FinOps Budget

**Status:** Accepted
**Date:** 2026-12-21

## Context

We need separate `dev`, `staging`, and `prod` environments for Miniflux while staying within our $100 AWS and $65 Azure credit ceilings (`docs/cost-policy.md`). Running three
live EKS clusters, three NAT Gateways, and three RDS instances simultaneously would burn the credit in days, while having only a single `dev` environment would not prove
multi-environment isolation or promotion discipline.

## Options

- **Option 1 — Three live cloud environments (separate clusters/VPCs for dev, staging, prod):**
    this live cloud environment will enable true isolation and testing, but it's too expensive for our budget. as each environment will need an exact replica of the infrastructure.
- **Option 2 — Single Terraform folder using `terraform workspace` (`dev`, `staging`, `prod`):**
    Terraform workspace allows for the same codebase to be used across different environments, but it can lead to confusion and potential errors if not managed properly.
- **Option 3 — Separate Terraform env folders (`envs/{dev,staging,prod}`) with apply on `dev` + CI `terraform plan` on all three, and namespace isolation on one cluster:**
    with env folders it allows us to maintain a clear separation of concerns while minimizing costs. and developer and several team can test and ship features across different environments. without affecting production. and the multi namespace help minimize cost. by namespace isolation but still in one cluster machine. this keeps the spend near zero

## Decision

1. How Terraform separates dev/staging/prod (state keys under `aws/*`, non-overlapping CIDRs `10.10/10.20/10.30`, shared modules): each environment's state key are kept in one shared bootstrap s3 bucket using isolated keys on aws (aws/dev/ aws/staging/ aws/prod/). and different and non-overlapping cidr are used for each environment.
2. What actually gets applied vs planned in CI (`/ci/gha-plan` on PRs vs `/ci/gha-apply` behind `environment: dev`).gha-plan runs terraform plan and outputs the results in PR. and gha-apply runs terraform apply.
3. How Kubernetes separates environments (namespaces on one cluster, promoted by Argo CD): kubernetes uses namespaces to isolate resources and workloads, which will be promoted by argocd in each namespace. 
4. Our single NAT Gateway + $0 S3 Gateway Endpoint trade-off.: S3 gateway endpoint is free and only for s3 connection, but the clusters wouuld need to pull updates from the internet and nat gateway helps make that possible. as it is a one way traffic. and ecr stores container image layers in s3, so the $0 s3 gateway endpoint keeps eks image pulls off the nat gateway, and lowering image pull fetch cost.

## Consequences

- **Positive:** The multi namespace help reduce cost, whilst having isolated environment, and for future promotion to separate account
- **Negative / Trade-offs:**  terraform plan does on stag and prod does not catch error, as would apply. and single cluster blast radius, of such of downtime on the cluster itself, would affect all three at once. single-AZ NAT Gateway (VPC subnets and EKS nodes span 2 AZs; only outbound NAT egress is single-AZ).

- **How we would change this in funded production:** 
i would keep prod, separate from staging and dev it its own account. it also make promoting pro easy, as each environment would have its own dedicated backend.tf file. so prod will point to a different bucket in a different account. and only limit certain account or user access to it. setup multi az for both the nat and the eks cluster for high availabilty