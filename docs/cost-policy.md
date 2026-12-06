# Cost Budgets

## Budgets

- AWS: ceiling $100, contingency $50, with alerts at 50% and 80%.
- Azure: ceiling $65, contingency $34, with alerts at 50% and 80%. 

> Budgets only alert; they don't stop spending.

## Record

Record the session in the ledger below from real billing data, which points to `docs/cost-ledger.md`

## Never Rules

1. Never destroy, the state backend and the backup storage.
2. Never create	AWS Organizations or Control Tower.


## Session Guidelines

- Before: confirm identity, write what's being created, terraform plan. 
- After: destroy plan, apply it, verify nothing is left (clusters, disks, public IPs, NAT gateways).
- During: one cloud at a time; never EKS and AKS together unless a test needs it.
- Nightly destroy rule; A scheduled job Terraform destroys anything still running overnight; at most one night left up.

## Tags

Tags are used to identify and categorize resources. The following tags are used in this project:

- Project=miniflux-platform, Owner=success, Env=dev|staging|prod, ExpiresOn=YYYY-MM-DD 