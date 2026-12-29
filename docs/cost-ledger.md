# Cost ledger

## Daily Cost Ledger

|Date| Provider | Start Credit balance | Session cost | Remaining Credit | Notes |
|---|---|---|---|---|---|
| 4 Dec | AWS | $150.34 | $0 | $150.34 | Nothing yet |
| 4 Dec | Azure | $99.94 | $0 | $99.94 | Nothing yet |
| 16 Dec (Mon 14 Dec card) | AWS | $150.34 | $0.00 | $150.34 | Bootstrap S3 state bucket (SSE-S3, native `.tflock`), GitHub OIDC provider, `gha-plan`/`gha-apply` roles + boundary (`infrastructure/bootstrap/aws/`) |
| 20 Dec (Tue 15 Dec card) | AWS | $150.34 | ~$0.16 (est.) | ~$150.18 | Live `dev` VPC apply/verify/destroy (`20 added -> 20 destroyed`, ~3.1h single NAT GW + EIP; 0 leftovers confirmed; reconcile against Cost Explorer) |
| 21-22 Dec (Wed 16 Dec card) | AWS | ~$150.18 | ~$0.85 (est.) | ~$149.33 | Live `dev` VPC + EKS `1.36` apply/verify/destroy (`67 destroyed`, ~3.5h control plane/NAT + ~1.8h 2x `c7i-flex.large`; 0 clusters/volumes/LBs/NAT/EIPs/VPCs left; reconcile against Cost Explorer) |
| 24-26 Dec (Thu 17 Dec card — idle window) | AWS | ~$149.33 | ~$18.00 (reconciled share of $29.60 Dec gross) | ~$131.33 | `dev` EKS stayed up ~55h over Christmas break while CGNAT IP rotation blocked `kubectl`; tore down via CI run `52014621594` (71 destroyed; AWS Cost Explorer Dec 1–29 gross total `$29.60` incl. unrelated Zabbix EC2/Route53, net `$0.00` under credits) |
| 29 Dec (Thu 17 Dec card — live verification) | AWS | ~$131.33 | ~$0.85 (est.) | ~$130.48 | Live `dev` EKS via CI apply `52549625960` (~2.75h) + Kyverno `3.10.0` + Argo CD `10.20.12` (`SEC-009`, `SEC-010`, `SEC-011`, `SEC-012`, `AWS-005`), clean K8s delete (`0` CSI vols) + CI destroy `52578275881` |
| 29 Dec (Fri 18 + Sat 19 Dec cards) | AWS | ~$130.48 | ~$0.45 (est.) | ~$130.03 | Live `dev` VPC + EKS `1.36` + RDS `17.12` (`db.t4g.micro`) via CI runs `52598930695`/`52604562250` (~1.25h), proved `AWS-006`, `SEC-013`, `SEC-014` (CloudTrail `$0`), `AWS-008` (drift), `PERF-001` (k6 20 VUs 3m), and unattended `nightly-destroy.yml` `52610245373` (`0` leftovers across all 8 checks) |