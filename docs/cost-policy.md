# Cost Policy and Budgets

## Budgets

- **AWS:** $100 ceiling ($50 contingency), with alerts at 50% actual, 80% actual, and 100% forecast.
- **Azure:** $65 ceiling ($34 contingency), with alerts at 50% actual, 80% actual, and 100% forecast.

> Budgets only send alerts. They do not stop cloud spending.

## Ledger

Log every cloud session from real billing data in `docs/cost-ledger.md`.

## Never Rules

1. Never destroy the Terraform state backend or independent backup storage during normal sessions.
2. Never create AWS Organizations or AWS Control Tower (it ends the AWS free plan immediately).

## Cloud Session Rules

- **Before:** Confirm your active identity (`aws sts get-caller-identity` / `az account show`), note what you are creating, and read `terraform plan` first.
- **During:** Run one cloud at a time. Do not run EKS and AKS together unless a test specifically needs both.
- **After:** Run `terraform plan -destroy`, apply it, and check that nothing is left behind (clusters, disks, snapshots, public IPs, load balancers, NAT gateways).
- **Overnight rule:** Destroy the stack the same day. At most one night up if a task is mid-way, never two nights in a row.

## Mandatory Tags

Every cloud resource must carry these tags:

- `Project=miniflux-platform`
- `Owner=success`
- `Env=dev|staging|prod`
- `ExpiresOn=YYYY-MM-DD`
