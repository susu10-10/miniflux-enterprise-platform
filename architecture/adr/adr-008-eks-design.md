# ADR-008: Amazon EKS Cluster Architecture, Access, and Pod Identity

**Status:** Accepted
**Date:** 2026-12-21

## Context

We need a production-conscious Amazon EKS cluster in our private VPC subnets (`10.10.16.0/20`, `10.10.32.0/20`) that enforces Kubernetes NetworkPolicies, runs workloads with
zero static AWS keys, stays within our $100 AWS budget, and can be managed by our least-privilege `/ci/gha-apply` CI role without violating our IAM permissions boundary.

## Options

- **Module structure — Hand-roll all EKS Terraform resources vs. Call community module directly in each env vs. Thin wrapper module (`infrastructure/modules/aws-eks`) pinned to
`terraform-aws-modules/eks/aws` `21.30.2`:**
     community modules come with so many resources and writting out own custom modules, was needed so we work with only the resources we needed and also less modules and submodules to download. and pinning the community modules helps to keep boilerplate out of the repo and still enforcing guardrails across all environment.
- **API endpoint access — Public `0.0.0.0/0` vs. Private-only (requires bastion/VPN) vs. Private + Public restricted to operator `/32`:**  private-only requires paying for a bastion host or AWS Client VPN (~$70+/mo) just to run kubectl from WSL. Private + /32-restricted public gives us $0 access while blocking 0.0.0.0/0. this only allow 1 ip address rather than many. so it reduces access.(and in funded prod, we'd switch to private-only behind a VPN/bastion).

- **Cluster auth — Legacy `aws-auth` ConfigMap vs. EKS `API` mode (Access Entries):**
    this is the modern way of controlling how users and github runners are granted access to the cluster. it solves the chicken and egg problem and zero lockout risk. 
- **Pod AWS credentials — Static keys vs. Legacy IRSA (OIDC provider per cluster) vs. EKS Pod Identity (`enable_irsa = false`) + IMDSv2 `hop_limit = 1`:** irsa was the old method of pod identity and access to aws services. legacy IRSA requires creating a separate IAM OIDC Identity Provider for every EKS cluster and
  hardcoding that cluster's OIDC issuer URL in every IAM role's trust policy — rebuild the cluster and every trust policy breaks. With EKS Pod Identity, it reduces the management burden.roles simply trust pods.eks.amazonaws.com once (sts:AssumeRole + sts:TagSession) and work cleanly across any cluster rebuild. hop_limit =1 drop any traffic that has more than 1 hop. pods with namespace need two hops to reach there by getting access denied.

## Decision

- Pinned `terraform-aws-modules/eks/aws` `21.30.2`, Kubernetes `1.36` (standard support $0.10/hr vs $0.60/hr extended support), AL2023 managed node group (`t3.medium`, min 1 / 
desired 2 / max 3) in private subnets only.
- Endpoint & auth (`private + /32 public`, `API` mode granting cluster-admin only to `user/sulinger`).
- Core add-ons (`vpc-cni` with `enableNetworkPolicy = "true"`, `eks-pod-identity-agent`, `kube-proxy`, `coredns`, `aws-ebs-csi-driver` via Pod Identity for encrypted `gp3`).
- Security & CI compatibility (KMS etcd encryption with 7-day deletion + rotation, 7-day `api`/`audit`/`authenticator` logs, `/miniflux/` path + `permissions_boundary` on all
EKS roles and `encryption_policy_path`).

## Consequences

- **Positive:** Improved security through zero static AWS keys, reduced management overhead with EKS Pod Identity, and better compliance with least-privilege principles.
- **Negative / Trade-offs:** rotating home IP requires updating `/32` CIDR; public endpoint triggers Trivy `AVD-AWS-0040` /
Checkov `CKV_AWS_39` (documented in `docs/security-exceptions.md`); KMS key sits in 7-day pending deletion after destroy; dependency on upstream `terraform-aws-modules/eks/aws`
major releases.
- **Supersedes / Updates:** Notes that AWS workload identity moves from IRSA (initially listed in `adr-002-cloudenv.md`) to EKS Pod Identity.
