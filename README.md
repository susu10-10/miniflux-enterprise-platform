# Multi-Cloud GitOps Platform (Miniflux + PostgreSQL)

## What This Is

This project is a security team’s CVE and advisory feed reader built on Miniflux and PostgreSQL. It is been built on to run on both AWS and Azure using one shared deployment and supply-chain security standard (see [Project Charter](docs/charter.md) and [Architecture Decision Records](architecture/adr/)).

## Architecture

> **Placeholder:** Architecture diagram and component breakdown will be added here once the core deployment manifests and multi-cloud overlays are finalized.


## Architecture Decision Records (ADRs)

Every major technical choice in this project is documented in `architecture/adr/`:

| ADR | Title | Status | Summary |
| :--- | :--- | :--- | :--- |
| **[ADR-001](architecture/adr/adr-001-miniflux.md)** | Select Miniflux and PostgreSQL for the Application | Accepted | Chose a lightweight, stateless Go app + strict PostgreSQL backend over Linkding and Umami. |
| **[ADR-002](architecture/adr/adr-002-cloudenv.md)** | Use One Shared Standard Across Two Cloud Environments | Accepted | Enforced a single portable deployment standard across both clouds to simplify operations. |
| **[ADR-003](architecture/adr/adr-003-localenv.md)** | Deploy Locally First Before Any Cloud Environment | Accepted | Validated app and DB wiring locally to cut troubleshooting time and cloud costs. |
| **[ADR-004](architecture/adr/adr-004-gitops.md)** | GitOps Delivery with Argo CD | Proposed | Adopted pull-based GitOps (`dev → staging → prod`) with approval gates for production. |
| **[ADR-005](architecture/adr/adr-005-imgsigned.md)** |Image Signing with Cosign and Admission Verification with Kyverno | Proposed | Added keyless OIDC image signing, and admission verification. |
| **[ADR-006](architecture/adr/adr-006-secret-scanner.md)** | Implement Secret Scanning with Betterleaks and GitHub Push Protection | Accepted | Integrated security measures such as Betterleaks, Trivy. |

---

## Local-First Quickstart

[Placeholder: Quickstart instructions for setting up the local development environment]



## Phase Gates

Each phase ends with a gate check

| Gate | Date | What must be working | Status |
| :--- | :--- | :--- | :--- |
| **Phase 1. Local platform** | Sat 12 Dec | Miniflux + PostgreSQL on kind, backup restored, security baseline enforced, CI security pipeline failing on bad input, metrics scraped, k6 smoke result | Not started |
| **Phase 2. AWS** | Sat 19 Dec | Terraform VPC + EKS + ECR + RDS, OIDC, Pod Identity, signed image admitted, unsigned rejected, Argo CD promotion, clean teardown, cost reconciled | Not started |
| **Phase 3. Azure** | Sat 26 Dec | Terraform VNet + AKS + ACR + PostgreSQL, Entra federation, Workload Identity, Key Vault, Azure Policy blocking, Azure DevOps mirror pipeline, clean teardown | Not started |
| **Phase 4. Security + performance** | Tue 29 Dec | 5 security tests and k6/HPA report with evidence | Not started |
| **Phase 5. Recovery + operations + leadership** | Sat 2 Jan | Rollback, DB restore with RTO/RPO, 3 incidents with postmortems, governance pack, leadership pack | Not started |
| **Phase 6. Release** | Tue 5 Jan | v1.0.0 tagged, all cloud resources destroyed, evidence links verified | Not started |


## Evidence Index

> **Placeholder:** Links to verification logs, admission policy test outputs, signed image digests, backup/restore proofs, and deployment screenshots will be indexed here as each gate is completed.

## What Is Not Built

Scope boundaries, deferred features, and items intentionally excluded from this build are documented in **[Project Charter](docs/charter.md)**
