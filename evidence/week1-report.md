# Week 1 Report on Local Setup

## What was Built

- Local development environment setup; setting up docker, helm, kind, kubectl, configuring memory and swap. 
- Configure Git and the project structure: branch protection rules. 
- Miniflux installation and configuration; installing various helm repos and chart, pulling the images, setting up postgres and the miniflux application via the manifest files, and adding the feeds. to fetch.
- Testing the persistent database and restore
- implementing Security best practices such as; pSA, RBAc, security context, network policies. pre-commit hooks, Trivy, and Falco
- Prometheus integration for monitoring and testing SLIs of the application such as; grafana, loki alloy and k6
- Implemented the security pipeline: setup and tested a working Ci Security Pipeline that enforces 5 checks to ensure security and best pracitces on the configuration and code base. before reaching main branch. and an SBOM artifact was added. 


## Gate 1 Checklist

| Check | Strick Mark | Evidence Verified on Disk |
| --- | --- | --- |
|App works  | PASS (once curl = OK above) | evidence/monitoring/day03-app-running.txt + live fresh check |
|Restore proven        | PASS                                        | evidence/recovery/REC-001-local-restore.md (empty diff, RTO 131s, RPO 5m 13s)
Security block proven | PASS (once nginx:latest + can-i pass above) | evidence/security/SEC-004-kyverno-deny.md, SEC-003-rbac-can-i.md
CI blocks bad input   | PASS                                        | evidence/security/SEC-007-ci-red-green.md + SEC-007-ci-red.png (PR #19 green / PR #20 red)
Metrics scraped       | PASS                                        | evidence/monitoring/MON-001-dashboard.png (2/2 UP in Prometheus)
Logs searchable       | PASS                                        | evidence/monitoring/MON-002-loki-query.png (Loki + Alloy live logs)
Load smoke            | PASS                                        | evidence/performance/PERF-000-smoke.json (0.00% failed, p(95)=16.35ms)
Rebuild               | FAIL (1 allowed non-mandatory gap)          | Log target date to re-time local-down → local-up → kubectl apply -k (per Gate 1 rule: 1 non-mandatory row logged with a fix date still PASSES Gate 1!)


## Honest Gaps and Trade-offs

- The local development environment setup is time-consuming and requires a good understanding of the tools involved.
- Falco was verified and then removed later, to help free up memory 
- ssl mode was set to disabled for just local testing only.

## AI Usage and issue i found

- verifying 4/4 GitHub Action SHAs
- pushing back on ADR-007
- catching Grafana OOMKilled 137 + GET /login 405
- fixing NetworkPolicy & RBAC!.

## Top 3 Risks for Next Week (AWS)

- AWS credit ends 6 Jan
- NAT Gateway / EKS cost drivers 
- same-day teardown after every lab or milestone
- IAM billing access + OIDC/Pod Identity
- switching Postgres to private RDS with TLS.
