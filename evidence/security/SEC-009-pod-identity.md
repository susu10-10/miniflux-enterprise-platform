# SEC-009: Amazon EKS Pod Identity Positive & Negative Proof (Zero Static Keys)

- **Experiment ID:** SEC-009
- **Objective:** To prove workloads in `miniflux-dev` assume least-privilege IAM roles via EKS Pod Identity (`pods.eks.amazonaws.com`) with zero static AWS keys, while pods without a Pod Identity association receive no AWS credentials (and cannot fall back to the EC2 worker node's IAM instance profile thanks to IMDSv2 `http_put_response_hop_limit = 1`).
- **Hypothesis:** Workloads with a configured Pod Identity association receive temporary STS credentials automatically from `eks-pod-identity-agent`; a pod using the `default` ServiceAccount with no association fails with `NoCredentials`.
- **Environment:** EKS `miniflux-dev` (`1.36`, `us-east-1`), `eks-pod-identity-agent` (`v1.5.0-eksbuild.3`), `enable_irsa = false`, EC2 node launch template `metadata_options = { http_tokens = "required", http_put_response_hop_limit = 1 }`, date `2026-12-22`.
- **Test:**
  1. Verified `aws-ebs-csi-driver` bound to `/miniflux/miniflux-dev-ebs-csi-driver` via Pod Identity (`kube-system/ebs-csi-controller-sa`) provisioned a live encrypted `2Gi gp3` EBS volume (`pvc-9fa56e24-018e-4b59-a4d5-13ff011aa943`) with zero static keys.
  2. Verified Terraform created the `s3:ListBucket`-only IAM role `/miniflux/miniflux-dev-pod-identity-smoke-test` (capped by `miniflux-permissions-boundary`) and Pod Identity association `a-6fd3hvgglfxiyozxb` for `miniflux/pod-identity-smoke-test`.
  3. Ran `pod-id-pos` (`public.ecr.aws/aws-cli/aws-cli:2.43.3`, `serviceAccountName: pod-identity-smoke-test`) calling `aws sts get-caller-identity && aws s3 ls s3://miniflux-ep-tfstate-susu10-10`.
  4. Ran `pod-id-neg` (`public.ecr.aws/aws-cli/aws-cli:2.43.3`, `serviceAccountName: default`) calling `aws s3 ls s3://miniflux-ep-tfstate-susu10-10`.
- **Expected Result:** Pod Identity workloads authenticate keylessly and succeed; `pod-id-neg` fails with `NoCredentials`.
- **Actual Result:**
  - **Live Workload Pod Identity (`aws-ebs-csi-driver`, PASS):** Initially failed with `AccessDeniedException` on `eks-auth:AssumeRoleForPodIdentity` (blocked by `miniflux-permissions-boundary`). After adding `eks-auth:AssumeRoleForPodIdentity` to the boundary, both `ebs-csi-controller` pods went `6/6 Running` and provisioned the `gp3` EBS volume for `postgres-0` with zero static keys.
  - **Positive Smoke Pod (`pod-id-pos`, PASS — explicit stdout captured 2026-12-29):**
    ```text
    {
        "UserId": "AROA2NVKJ4OVUDNL5V3QN:eks-miniflux-d-pod-id-pos-3182911b-5977-427e-b475-7afa3bfa4eaf",
        "Account": "<AWS_ACCOUNT_ID>",
        "Arn": "arn:aws:sts::<AWS_ACCOUNT_ID>:assumed-role/miniflux-dev-pod-identity-smoke-test/eks-miniflux-d-pod-id-pos-3182911b-5977-427e-b475-7afa3bfa4eaf"
    }
                               PRE aws/
                               PRE bootstrap/
    ```
    Also verified live on Kyverno `kyverno-admission-controller` assuming `/miniflux/miniflux-dev-kyverno-ecr-read` via Pod Identity (`AWS_CONTAINER_CREDENTIALS_FULL_URI` + `AWS_CONTAINER_AUTHORIZATION_TOKEN_FILE`) to verify private ECR Cosign signatures in `SEC-011` and `SEC-012`.
  - **Negative Smoke Pod (`pod-id-neg`, PASS — blocked):**
    ```text
    aws: [ERROR]: An error occurred (NoCredentials): Unable to locate credentials.
    pod miniflux/pod-id-neg terminated (Error)
    ```
    Confirmed both that the `default` ServiceAccount has no Pod Identity credentials AND that `http_put_response_hop_limit = 1` blocked fallback to the EC2 worker node's IAM instance profile.
- **Analysis:** Testing Pod Identity live under a real IAM Permissions Boundary caught a subtle AWS IAM detail: `eks-auth:AssumeRoleForPodIdentity` is in a separate `eks-auth:` service prefix not covered by `eks:*`. Fixing the boundary in `infrastructure/bootstrap/aws/iam-oidc.tf` kept strict least privilege while enabling Pod Identity across all worker nodes.
- **Remediation:** Added `"eks-auth:AssumeRoleForPodIdentity"` strictly to `miniflux_permissions_boundary` (not `gha-apply`) and kept `hop_limit = 1` on all EKS worker nodes.
- **Retest:** 2026-12-29 — `pod-id-pos` explicit stdout, `aws-ebs-csi-driver` Pod Identity, `kyverno-ecr-read` Pod Identity, and `pod-id-neg` `NoCredentials` all verified live.
