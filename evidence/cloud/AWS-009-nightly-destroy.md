# AWS-009: Unattended Nightly AWS Dev Destroy Safety Net

- **Experiment ID:** AWS-009
- **Objective:** To prove `.github/workflows/nightly-destroy.yml` tears down a live `aws/dev` stack (VPC, EKS, and private RDS) unattended via the protected-main `dev-destroy` GitHub Environment and verifies zero billable Miniflux resources remain.
- **Hypothesis:** Dispatching `nightly-destroy.yml` on `main` assumes `/ci/gha-apply` through `dev-destroy`, destroys the entire `aws/dev` stack cleanly, and passes all 8 resource leftover checks at `0`.
- **Environment:** AWS `us-east-1`, GitHub Environment `dev-destroy` (`protected_branches=true`, no manual reviewer), `.github/workflows/nightly-destroy.yml` run `52610245373`, date `2026-12-29`.
- **Test:**
  1. Cleaned up Kubernetes workloads (`k6-eks-load` Job and `argocd` `Application/miniflux-dev`).
  2. Triggered `gh workflow run nightly-destroy.yml` on `main` (run `52610245373`).
  3. Watched the run to completion and inspected the post-destroy 8-resource sweep output.
- **Expected Result:** Workflow finishes green unattended with `0` leftovers across EKS, RDS, EBS volumes, CSI volumes, load balancers, NAT gateways, EIPs, and VPCs.
- **Actual Result (PASS):**
  - Run `52610245373` completed with `success` in `12m7s`.
  - Exact post-destroy sweep output:
    ```text
    Post-destroy leftovers — EKS: 0, RDS: 0, EBS Vols: 0, CSI Vols: 0, LBs: 0, NAT GWs: 0, EIPs: 0, VPCs: 0
    ```
- **Analysis:** Locking `dev-destroy` to protected branches only (`main`) prevents feature branches or PRs from invoking destructive runs, while removing the manual reviewer gate on `dev-destroy` ensures the `0 0 * * *` UTC cron actually tears down any forgotten dev cluster overnight.
- **Remediation:** None required.
- **Retest:** 2026-12-29 (verified live in run `52610245373`).
