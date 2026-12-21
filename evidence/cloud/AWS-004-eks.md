# AWS-004: Dev EKS Cluster Apply, Live Verification, and Clean Destroy

- **Experiment ID:** AWS-004
- **Objective:** To prove the pinned EKS wrapper module (`infrastructure/modules/aws-eks/`, wrapping `terraform-aws-modules/eks/aws` `21.30.2`) builds a private-subnet EKS `1.36` cluster reachable only from the operator `/32` IP using `API` access entries, runs all core add-ons including VPC CNI NetworkPolicy enforcement and `aws-ebs-csi-driver` via Pod Identity, provisions encrypted `gp3` storage, and destroys cleanly to zero billable leftovers.
- **Hypothesis:** `terraform apply` creates the VPC + EKS stack cleanly (`67` total resources), both worker nodes join in private subnets with `<none>` external IPs, all 5 EKS add-ons run healthy, Postgres binds a `gp3` PVC, and `terraform apply destroy.tfplan` removes all `67` resources with zero clusters, EBS volumes, Load Balancers, NAT Gateways, EIPs, or Miniflux VPCs remaining.
- **Environment:** AWS (`us-east-1`), Terraform `v1.15.8`, AWS provider `v6.75.0`, `terraform-aws-modules/eks/aws` `21.30.2`, remote S3 state (`aws/dev/terraform.tfstate` with `use_lockfile = true`), branch `feat/aws-eks`, date `2026-12-21` / `2026-12-22`.
- **Test:**
  1. Ran `terraform init`, `terraform plan -out=tfplan`, and `terraform apply tfplan` in `infrastructure/aws/envs/dev/`.
  2. Verified cluster config, private-only node IPs (`kubectl get nodes -o wide`), add-ons (`aws eks list-addons`, `kubectl -n kube-system get pods -o wide`), and `aws-node` NetworkPolicy agent flags.
  3. Deployed `kubernetes/overlays/aws-dev` and verified `gp3` EBS volume provisioning on `postgres-0`.
  4. Deleted namespace `miniflux` first so the EBS CSI driver deleted the `gp3` volume cleanly, ran `terraform plan -destroy -out=destroy.tfplan && terraform apply destroy.tfplan`, and ran the 6-resource leftover sweep.
- **Expected Result:** EKS `1.36` active (`API` auth mode, private + `/32` public endpoint), 2 private nodes `Ready`, 5 add-ons running, `postgres-0` `Bound` on `gp3`, then `67 destroyed` and `0` leftovers.
- **Actual Result (PASS):**
  - **Cluster Config (redacted):**
    - Name / Version: `miniflux-dev` / `1.36` (`platform_version: eks.19`, `upgrade_policy` updated to `STANDARD`)
    - Authentication: `API` (`bootstrap_cluster_creator_admin_permissions = false`, single access entry for `user/sulinger` with `AmazonEKSClusterAdminPolicy`)
    - Endpoints: `endpoint_private_access = true`, `endpoint_public_access = true`, `public_access_cidrs = ["<OPERATOR_IP>/32"]`
    - Control-plane logs: `["api", "audit", "authenticator"]` (7-day retention); etcd secrets encrypted with rotating KMS CMK (7-day deletion window)
  - **Worker Nodes (`AL2023_x86_64_STANDARD`, `2x c7i-flex.large`, IMDSv2 `hop_limit = 1`):**
    - `ip-10-10-31-238.ec2.internal` — `Ready`, `v1.36.7-eks-609cc31`, `INTERNAL-IP: 10.10.31.238`, `EXTERNAL-IP: <none>`
    - `ip-10-10-46-96.ec2.internal` — `Ready`, `v1.36.7-eks-609cc31`, `INTERNAL-IP: 10.10.46.96`, `EXTERNAL-IP: <none>`
  - **Add-ons (5/5 Running):**
    - `vpc-cni` (`v1.23.4-eksbuild.3`, `aws-node` `2/2 Running`, `--enable-network-policy=true`, `aws-network-policy-agent:v1.6.1-eksbuild.1`)
    - `coredns` (`v1.14.7-eksbuild.48`, `2/2` pods `Running`)
    - `kube-proxy` (`v1.36.0-eksbuild.75`, `2/2` pods `Running`)
    - `eks-pod-identity-agent` (`v1.5.0-eksbuild.3`, `2/2` pods `Running`)
    - `aws-ebs-csi-driver` (`v1.70.0-eksbuild.1`, `ebs-csi-controller` `6/6 Running` ×2 via Pod Identity, `ebs-csi-node` `3/3 Running` ×2)
  - **Storage (`aws-dev` overlay):** `persistentvolumeclaim/data-postgres-0` -> `Bound` (`2Gi`, `RWO`, StorageClass `gp3`), `pod/postgres-0` `1/1 Running`.
  - **Destroy:** `Apply complete! Resources: 0 added, 0 changed, 67 destroyed.`
  - **Post-Destroy Sweep (all 6 empty):** `0` EKS clusters, `0` Miniflux EBS volumes, `0` Load Balancers, `0` NAT Gateways, `0` Elastic IPs, `0` Miniflux VPCs.
  - **Uptime & Estimated Session Cost:** Control plane + NAT GW ~3.5h (`20:01Z`–`23:32Z`), 2× `c7i-flex.large` nodes ~1.8h -> **~$0.85 estimated** (reconcile against AWS Cost Explorer).
- **Analysis (Three Real-World Catches Resolved Live):**
  1. **AWS Free Account Plan blocked `t3.medium`:** `InvalidParameterCombination` on `t3.medium`. Queried `aws ec2 describe-instance-types --filters Name=free-tier-eligible,Values=true` and switched to `c7i-flex.large` (2 vCPU, 4 GiB RAM, 29 pods/node vs 17 on `t3.medium`, Free-Plan eligible).
  2. **Permissions boundary blocked Pod Identity node agent:** `ebs-csi-controller` logged `AccessDeniedException` on `eks-auth:AssumeRoleForPodIdentity` because AWS uses a separate `eks-auth:` IAM prefix outside `eks:*`. Adding `eks-auth:AssumeRoleForPodIdentity` to `miniflux_permissions_boundary` in `infrastructure/bootstrap/aws/iam-oidc.tf` fixed it immediately.
  3. **EKS add-on recreate conflict:** Default `preserve = true` and `resolve_conflicts_on_create = "NONE"` left `ValidatingAdmissionPolicy ebs-csi-node` behind after timeout. Setting `preserve = false` and `resolve_conflicts_on_create = "OVERWRITE"` made `aws-ebs-csi-driver` cleanly reproducible.
- **Remediation:** Committed all three fixes plus explicit `upgrade_policy = { support_type = "STANDARD" }` in `infrastructure/modules/aws-eks/main.tf`.
- **Retest:** 2026-12-22 — `apply` succeeded cleanly, all 5 add-ons + private nodes + `gp3` PVC verified, and `67 destroyed` with `0` leftovers confirmed.
