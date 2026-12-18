# Week 1 Report: Local Platform (Gate 1)

## What Was Built

- Set up the local WSL2 environment with Docker, Helm, kind, and kubectl, and capped memory/swap.
- Set up Git, repo layout, Betterleaks pre-commit hook, and branch protection on `main`.
- Deployed PostgreSQL 17 and Miniflux (`web`, `scheduler`, `migrate` Job) via Kustomize manifests and added 5 public security feeds.
- Ran pod-delete persistence (`REC-000`) and full PVC-loss backup/restore (`REC-001`) drills.
- Hardened the cluster with Pod Security `restricted`, least-privilege RBAC, pod securityContexts, 6 NetworkPolicies, Kyverno admission policies, Trivy config scans, and Falco (`modern_ebpf`).
- Added Prometheus, Grafana, Loki, and Grafana Alloy for metrics and logs, drafted SLIs/SLOs, and ran a k6 smoke test.
- Built a 5-job GitHub Actions security CI pipeline (`Lint`, `Secrets`, `SAST`, `IaC`, `Image Build and Scan`) with an SPDX SBOM artifact, and proved it blocks bad PRs.

## Gate 1 Checklist

| Check | Result | Evidence Verified on Disk |
| :--- | :--- | :--- |
| App works | PASS | `evidence/monitoring/day03-app-running.txt` + fresh `/healthcheck` OK |
| Restore proven | PASS | `evidence/recovery/REC-001-local-restore.md` (empty diff, RTO `131s`, RPO `5m 13s`) |
| Security block proven | PASS | `evidence/security/SEC-004-kyverno-deny.md`, `evidence/security/SEC-003-rbac-can-i.md` |
| CI blocks bad input | PASS | `evidence/security/SEC-007-ci-red-green.md`, `evidence/security/SEC-007-ci-red.png` (PR #19 green / PR #20 red) |
| Metrics scraped | PASS | `evidence/monitoring/MON-001-dashboard.png` (2/2 UP in Prometheus) |
| Logs searchable | PASS | `evidence/monitoring/MON-002-loki-query.png` (Loki + Alloy live logs) |
| Load smoke | PASS | `evidence/performance/PERF-000-smoke.json` (`0.00%` failed, `p(95)=16.35ms`) |
| Rebuild | FAIL (1 allowed non-mandatory gap) | Target fix date: `2026-12-28` — re-time `local-down.sh` → `local-up.sh` → `kubectl apply -k` and record duration (per Gate 1 rule, 1 non-mandatory gap with a fix date passes Gate 1) |

## Honest Gaps and Trade-Offs

- Local cluster setup takes real care and memory tuning on a 16 GB laptop.
- Falco was verified (`SEC-006`) and then uninstalled locally to free WSL RAM.
- `sslmode=disable` is used for local `kind` testing only (switched to `sslmode=require` on cloud RDS/Azure PostgreSQL).

## AI Usage and Issues Caught

- Verified all 4 GitHub Action commit SHAs with `gh release verify`.
- Pushed back on ADR-007 scope before locking decisions.
- Caught Grafana `OOMKilled` (`exitCode=137`) and `GET /login` returning `405` in k6.
- Caught and fixed NetworkPolicy and RBAC gaps during review.

## Top Risks for Week 2 (AWS)

- AWS credit expires on `6 Jan 2027`.
- Hourly NAT Gateway and EKS control-plane costs if left running.
- Keeping strict same-day teardown discipline after every session.
- AWS billing access, OIDC trust policies, and EKS Pod Identity setup.
- Moving PostgreSQL to private RDS with TLS and External Secrets.
