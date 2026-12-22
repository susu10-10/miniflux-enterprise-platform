# Cost ledger

## Daily Cost Ledger

|Date| Provider | Start Credit balance | Session cost | Remaining Credit | Notes |
|---|---|---|---|---|---|
| 4 Dec | AWS | $150.34 | $0 | $150.34 | Nothing yet |
| 4 Dec | Azure | $99.94 | $0 | $99.94 | Nothing yet |
| 16 Dec (Mon 14 Dec card) | AWS | $150.34 | $0.00 | $150.34 | Bootstrap S3 state bucket (SSE-S3, native `.tflock`), GitHub OIDC provider, `gha-plan`/`gha-apply` roles + boundary (`infrastructure/bootstrap/aws/`) |
| 20 Dec (Tue 15 Dec card) | AWS | $150.34 | ~$0.16 (est.) | ~$150.18 | Live `dev` VPC apply/verify/destroy (`20 added -> 20 destroyed`, ~3.1h single NAT GW + EIP; 0 leftovers confirmed; reconcile against Cost Explorer) |
| 21-22 Dec (Wed 16 Dec card) | AWS | ~$150.18 | ~$0.85 (est.) | ~$149.33 | Live `dev` VPC + EKS `1.36` apply/verify/destroy (`67 destroyed`, ~3.5h control plane/NAT + ~1.8h 2x `c7i-flex.large`; 0 clusters/volumes/LBs/NAT/EIPs/VPCs left; reconcile against Cost Explorer) |