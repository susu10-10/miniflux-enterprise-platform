# Delegation Brief: Reusable AWS EKS Module (`infrastructure/modules/aws-eks/`)

## Goal
Build a reusable Terraform module at `infrastructure/modules/aws-eks/` that wraps the community EKS module (`terraform-aws-modules/eks/aws`) at a pinned version, providing an EKS cluster in private subnets reachable with the operator's own IAM identity (no shared kubeconfig secrets), with EKS Pod Identity ready and VPC CNI NetworkPolicies enforced.

Target evidence after live `dev` test:
- `evidence/cloud/AWS-004-eks.md` (version, endpoint config, add-ons, node IPs, uptime, cost)
- `evidence/security/SEC-009-pod-identity.md`
- `evidence/security/SEC-010-eks-netpol.md`
- `prompts/delegation-eks-module.md` (this brief with review notes added)

## Context
Read project rules and plans in `.agents/skills/`, `AGENTS.md`, `infrastructure/modules/aws-network/outputs.tf`, and `docs/cost-policy.md`.

## Must
- Private API endpoint enabled plus public API endpoint restricted to the operator's `/32` IP (never `0.0.0.0/0`).
- Authentication mode `API` (access entries only, no `aws-auth` ConfigMap).
- Managed add-ons: `vpc-cni` with `enableNetworkPolicy: "true"`, `coredns`, `kube-proxy`, `eks-pod-identity-agent` (plus `aws-ebs-csi-driver` with Pod Identity for `gp3` storage).
- 1 managed node group of `t3.medium`, `min_size = 1`, `max_size = 3`, `desired_size = 2`, in private subnets.
- Control-plane logs enabled for `api`, `audit`, and `authenticator` with short retention.
- Mandatory cost/ownership tags (`Project`, `Owner`, `Env`, `ExpiresOn`).

## Must Not
- Run `terraform apply` or mutate AWS.
- Create IAM users or static keys.
- Use extended-support EKS Kubernetes versions ($0.60/hr instead of $0.10/hr).
- Open the cluster API endpoint to `0.0.0.0/0`.

## Done When
- `terraform fmt`, `terraform validate`, `checkov`, and `trivy config` are clean, and `infrastructure/modules/aws-eks/README.md` lists inputs and outputs.
- Live `dev` nodes show only private IPs and `aws eks describe-cluster` proves public access is restricted to the operator's `/32` IP.
- The VPC CNI network policy agent is running and the deny test fails as expected on EKS.
- Pod Identity positive and negative tests behave as expected (zero static keys).
- Everything is destroyed with zero leftover clusters, EBS volumes, ENIs, or load balancers.

## Return
- The diff plus a 5-line summary of choices the agent made that this brief did not specify.

---

## Agent's 5 Unspecified Choices (For Human Review -> ADR-008)

1. **Pinned `terraform-aws-modules/eks/aws` at `21.30.2` and EKS `1.36` (AL2023):** `1.36` matches local `kind` and is verified on AWS standard support (`$0.10/hr`); `21.30.2` is the current AWS provider v6 release.
2. **Kept KMS secrets encryption (`create_kms_key = true`, 7-day deletion window, key rotation on) and disabled legacy IRSA (`enable_irsa = false`):** Satisfies etcd secrets encryption checks for pennies while active ($0 during pending deletion) and standardizes entirely on EKS Pod Identity instead of an extra IAM OIDC provider.
3. **Scoped all EKS-created IAM roles and the encryption policy to `/miniflux/` with `permissions_boundary`:** Required so least-privilege `/ci/gha-apply` can manage the exact same EKS stack in CI without `AccessDenied`.
4. **Enforced EC2 IMDSv2 with `http_put_response_hop_limit = 1` on worker nodes and wired `aws-ebs-csi-driver` via Pod Identity (`before_compute = true` on CNI/Pod Identity/kube-proxy):** Blocks pods from reaching EC2 node IMDS (since Pod Identity uses `169.254.170.23`), guarantees NetworkPolicy enforcement before nodes join, and enables `gp3` PVCs.
5. **Added an optional `pod_identity_smoke_test_bucket_arn` input (enabled only in `dev`):** Creates a least-privilege `s3:ListBucket`-only Pod Identity role + association for `miniflux/pod-identity-smoke-test` so `SEC-009` is reproducible and cleanly torn down by `terraform destroy`.

## Human Review Notes (Filled In After Diff Review & Live `dev` Verification)
- Choice 1 (`21.30.2` / EKS `1.36` / AL2023): **Keep** -> recorded in `architecture/adr/adr-008-eks-design.md` (updated node type from `t3.medium` to `c7i-flex.large` after AWS Free Plan check, and pinned `upgrade_policy.support_type = "STANDARD"`).
- Choice 2 (KMS 7d + `enable_irsa = false`): **Keep** -> recorded in `architecture/adr/adr-008-eks-design.md`.
- Choice 3 (`/miniflux/` path + boundary on cluster/node/EBS roles): **Keep** -> recorded in `architecture/adr/adr-008-eks-design.md` (live test also caught and fixed missing `eks-auth:AssumeRoleForPodIdentity` in bootstrap boundary).
- Choice 4 (IMDSv2 hop limit 1 + `before_compute` + EBS CSI Pod Identity): **Keep** -> recorded in `architecture/adr/adr-008-eks-design.md` (added `preserve = false` + `resolve_conflicts_on_create = "OVERWRITE"` on `aws-ebs-csi-driver`).
- Choice 5 (Optional `dev`-only Pod Identity smoke-test role): **Keep** -> verified cleanly created and destroyed (`67` resources -> `0` leftovers).
- Brief score (how many unexpected choices?): **5/5 kept, 0 rejected.** Next time add explicit AWS Free Plan `free-tier-eligible=true` instance filter and `upgrade_policy = STANDARD` into the Must section.
