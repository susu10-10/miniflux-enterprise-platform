# Project Charter

## Problem Statement

Business Problem: A security team needs a reliable, secure place to aggregate and read CVE and security advisories without relying on fragile local setups or single-vendor lock-in.

If given a production environment on Monday, could you design it, secure it, operate it, detect failures, recover it, explain your decisions and guide other engineers without a senior supervising every decision? This project proves end-to-end production readiness by building, hardening, and operating a real stateful workload across two clouds to one shared standard.

## Users

* **Primary End Users (Security Team):** This is for Security analysts and engineers that will consume aggregated CVE and security advisory feeds through Miniflux.
* **System Operator (Me):** Responsible for provisioning infrastructure, enforcing supply-chain and runtime security, operating GitOps delivery, and executing backup/restore drills.

## Scope

### In Scope

* Deploying **Miniflux (stateless Go app) + PostgreSQL (stateful database)** across **AWS (EKS + RDS)** and **Azure (AKS + Azure Database for PostgreSQL)** using one shared operational standard.
* Local-first validation on `kind` before cloud deployment rollout.
* Pull-based GitOps delivery with **Argo CD** (`dev → staging → prod` with PR approval gates).
* End-to-end supply-chain and runtime security (**Betterleaks, Trivy, Checkov, SBOM, Cosign keyless signing, Kyverno admission policies, NetworkPolicies, and Falco**).
* Automated database backups and verified disaster recovery drills.

### Out of Scope **What we will not build**

1. **Custom application feature development:** We are deploying and operating upstream Miniflux as-is, not modifying its Go source code or UI.
2. **Active-active multi-region traffic routing:** Both clouds run to one shared standard, without complex cross-cloud DNS load balancing or active-active database replication.
3. **Managed enterprise SIEM / SOAR integrations:** Telemetry and runtime alerts stay scoped to core cluster observability and Falco without building full SOC automation pipelines.
4. **Custom identity provider setup:** We use existing cloud-native workload identities (AWS EKS Pod Identity and Azure Entra Workload Identity) rather than self-hosting Keycloak/Dex.
5. **High-availability multi-AZ production sizing:** Clusters and databases run on lean, cost-capped instance tiers suitable for budget limits rather than full multi-AZ enterprise scale.

## Success Criteria

### Three mandatory gates (no score counts without them)

1. The application actually works on both clouds.
2. Security enforcement actually blocks at least one prohibited deployment, with evidence.
3. A PostgreSQL restore actually succeeds, with data verified.

## Constraints

* **Timeline:** 5 December 2026 – 10 January 2027 (5 weeks).
* **Compute:** Single laptop with **8 GB RAM allocated to WSL2**.
* **Team Size:** Solo engineer executing design, IaC, security, operations, and documentation.
* **Budget:** Strict cloud spend caps across AWS and Azure credits/free tiers. [Budget- Cost Policy](cost-policy.md)

## Timeline

* **Start Date:** 5 December 2026
* **Target Completion:** 10 January 2027
* **Execution Order:** Local validation (`kind`) → Cloud 1 completed end-to-end → Cloud 2 replicated to the same standard → Final evidence and recovery verification.

## Acceptance tracker

[## Acceptance tracker: 61 items](acceptance-tracker.md)

## Top 5 Risks & Mitigations

| # | Risk | Mitigation |
| :--- | :--- | :--- |
| **1** | **Laptop memory exhaustion (8 GB WSL2 cap)** causing `kind` or observability pods to OOM-crash. | Keep the local `kind` cluster to **1 control plane + 1 worker**, lower **Prometheus and Loki resource requests**, and **stop Falco during gate runs** to preserve RAM headroom. |
| **2** | **Cloud cost overrun** from leaving EKS/AKS clusters or managed Postgres instances running idle. | Set hard billing alerts and budget caps on both AWS and Azure, use minimal node sizes, and destroy cloud stacks cleanly after gate verification. |
| **3** | **Tools incompatible with WSL2 kernels (e.g., Falco)** blocking local progress. | Do not spend days debugging custom WSL2 kernels—validate Falco directly on managed cloud nodes (EKS/AKS) during cloud deployment. |
| **4** | **Deadline pressure** squeezing testing and recovery drills at the end of the timeline. | Build a minimum one-week schedule buffer before 10 January and complete Cloud 1 end-to-end before provisioning Cloud 2. |
| **5** | **Multi-cloud configuration drift** from maintaining two cloud environments. | Reuse shared modules and Kubernetes manifests, enforce **one shared operational standard across both clouds**, and **build Cloud 1 completely end-to-end before starting Cloud 2** (per ADR-002). |

