# ADR-002: Use One Shared Standard Across Two Cloud Environments

**Status:** Accepted
**Date:** 2026-12-06

## Context

Our security teams want to run our CVE and advisory reader application in an environment that can avoid single vendor lock-in, and also to reflect real-world operations where infrastructure is deployed in  multiple cloud environments (AWS and Azure), and at the same time, managing two clouds with their own tools and workflows can create possible configuration drift and doubles operational burden on a lean team. 

## Options

- One cloud only (AWS or Azure): this is the simplest approach, but it can limits the flexibility and scalability of the application across different cloud environments.
- Two cloud with separate management: This approach involves managing each cloud environment separately, which can lead to duplicated pipelines, and high maintenance overhead.
- One shared standards across both clouds: This approach will ensure that both environments are defined using a single, portable deployment and configuration standard (e.g., Kubernetes manifests, Terraform configurations) applied consistently.

## Decision

We will use one shared standard across both cloud environments, by building one cloud completely end-to-end with the same standard before starting the deployment in the second cloud, to ensure consistency and simplify management.

### What will stay the same vs what differs

What will stay the same:

- Kubernetes deployment manifest and policies
- Container images signed with Cosign and verified with Kyverno
- CI security Scan using Betterleaks
- CD deployment using pull-based GitOps workflowwith ArgoCD
- Shard CI Security checks (Betterleaks, Trivy, Checkov, and SBOM)
- Recource tagging and operational runbooks

What differs:

- Kubernetes cluster: Amazon EKS (AWS) vs. Azure Kubernetes Service / AKS (Azure)
- Managed databases: Amazon RDS for PostgreSQL vs. Azure Database for PostgreSQL
- Identity and Access: AWS IAM (IRSA) vs. Microsoft Entra ID (Workload Identity) & RBAC (resources)
- Secrets management: AWS Secrets Manager vs. Azure Key Vault

### Build order

We will complete and verify the entire application on our first cloud before provisioning the second. As finishing one cloud first, we can ensure that all the necessary components are working correctly before moving on to the next cloud. This approach lets us iron out the networking, identity, GitOps, and admission policies in one place, and then turn the second cloud to verify the portability of our shared standard.

## Consequences

- Consistent operations across both cloud environments, such as the deployment, secrets injections, and troubleshooting.
- Even with a shared standard, there is still a need for different set of IaC configurations for each cloud.
- Running two cloud costs more and requires maintaining expertise across two identity and networking models. but if there is a need to tighten the budget or stick to one provider, we can always fall back to a single cloud approach.
