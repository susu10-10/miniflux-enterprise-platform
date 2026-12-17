# Multi-Cloud GitOps Platform (Miniflux + PostgreSQL)

<!-- Build, Security & Repo Health -->
[![Security CI](https://github.com/susu10-10/miniflux-enterprise-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/susu10-10/miniflux-enterprise-platform/actions/workflows/ci.yml)
[![AWS OIDC](https://github.com/susu10-10/miniflux-enterprise-platform/actions/workflows/aws-whoami.yml/badge.svg)](https://github.com/susu10-10/miniflux-enterprise-platform/actions/workflows/aws-whoami.yml)
[![License](https://img.shields.io/github/license/susu10-10/miniflux-enterprise-platform)](LICENSE)
[![Open Issues](https://img.shields.io/github/issues/susu10-10/miniflux-enterprise-platform)](https://github.com/susu10-10/miniflux-enterprise-platform/issues)
[![Latest Release](https://img.shields.io/github/v/release/susu10-10/miniflux-enterprise-platform?include_prereleases&label=Release)](https://github.com/susu10-10/miniflux-enterprise-platform/releases)

<!-- Live Phase Milestone Progress -->
[![Phase 1: Local](https://img.shields.io/github/milestones/progress-percent/susu10-10/miniflux-enterprise-platform/1?label=Phase%201%20Local&color=brightgreen)](https://github.com/susu10-10/miniflux-enterprise-platform/milestone/1)
[![Phase 2: AWS](https://img.shields.io/github/milestones/progress-percent/susu10-10/miniflux-enterprise-platform/2?label=Phase%202%20AWS&color=FF9900)](https://github.com/susu10-10/miniflux-enterprise-platform/milestone/2)
[![Phase 3: Azure](https://img.shields.io/github/milestones/progress-percent/susu10-10/miniflux-enterprise-platform/3?label=Phase%203%20Azure&color=0078D4)](https://github.com/susu10-10/miniflux-enterprise-platform/milestone/3)
[![Phase 4: Sec & Perf](https://img.shields.io/github/milestones/progress-percent/susu10-10/miniflux-enterprise-platform/4?label=Phase%204%20Sec%2BPerf&color=purple)](https://github.com/susu10-10/miniflux-enterprise-platform/milestone/4)
[![Phase 5: DR & Ops](https://img.shields.io/github/milestones/progress-percent/susu10-10/miniflux-enterprise-platform/5?label=Phase%205%20DR%2BOps&color=teal)](https://github.com/susu10-10/miniflux-enterprise-platform/milestone/5)
[![Phase 6: Release](https://img.shields.io/github/milestones/progress-percent/susu10-10/miniflux-enterprise-platform/6?label=Phase%206%20Release&color=blue)](https://github.com/susu10-10/miniflux-enterprise-platform/milestone/6)

<!-- Platform Stack -->
![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.10-844FBA?logo=terraform&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-1.36-326CE5?logo=kubernetes&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-EKS%20%7C%20RDS%20%7C%20ECR-232F3E?logo=amazonwebservices&logoColor=white)
![Azure](https://img.shields.io/badge/Azure-AKS%20%7C%20ACR%20%7C%20KeyVault-0078D4?logo=microsoftazure&logoColor=white)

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
| **Phase 1. Local platform** | Sat 12 Dec | Miniflux + PostgreSQL on kind, backup restored, security baseline enforced, CI security pipeline failing on bad input, metrics scraped, k6 smoke result | Passed |
| **Phase 2. AWS** | Sat 19 Dec | Terraform VPC + EKS + ECR + RDS, OIDC, Pod Identity, signed image admitted, unsigned rejected, Argo CD promotion, clean teardown, cost reconciled | started |
| **Phase 3. Azure** | Sat 26 Dec | Terraform VNet + AKS + ACR + PostgreSQL, Entra federation, Workload Identity, Key Vault, Azure Policy blocking, Azure DevOps mirror pipeline, clean teardown | Not started |
| **Phase 4. Security + performance** | Tue 29 Dec | 5 security tests and k6/HPA report with evidence | Not started |
| **Phase 5. Recovery + operations + leadership** | Sat 2 Jan | Rollback, DB restore with RTO/RPO, 3 incidents with postmortems, governance pack, leadership pack | Not started |
| **Phase 6. Release** | Tue 5 Jan | v1.0.0 tagged, all cloud resources destroyed, evidence links verified | Not started |


## Evidence Index

> **Placeholder:** Links to verification logs, admission policy test outputs, signed image digests, backup/restore proofs, and deployment screenshots will be indexed here as each gate is completed.

## What Is Not Built

Scope boundaries, deferred features, and items intentionally excluded from this build are documented in **[Project Charter](docs/charter.md)**
