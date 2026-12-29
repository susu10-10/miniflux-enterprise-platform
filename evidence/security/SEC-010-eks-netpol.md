# SEC-010: EKS VPC CNI NetworkPolicy Agent, PSS Restricted, and RBAC Verification

- **Experiment ID:** SEC-010
- **Objective:** To verify that Amazon EKS enforces Kubernetes NetworkPolicies (via VPC CNI `enableNetworkPolicy = true`), Pod Security Admission (`restricted`), and least-privilege RBAC on the `miniflux` namespace using `kubernetes/overlays/aws-dev/`.
- **Hypothesis:** The `aws-node` DaemonSet runs `aws-network-policy-agent` with `--enable-network-policy=true`, all 6 NetworkPolicies apply cleanly, non-compliant pods are rejected by PSS `restricted`, and `dev-test` cannot read secrets or exec into pods.
- **Environment:** EKS `miniflux-dev` (`1.36`, `us-east-1`), `vpc-cni` `v1.23.4-eksbuild.3`, `kubernetes/overlays/aws-dev/`, date `2026-12-22`.
- **Test:**
  1. Inspected `aws-node` DaemonSet (`kubectl -n kube-system get ds aws-node -o yaml | grep -i -E "network-policy|ENABLE_NETWORK_POLICY"`) and pod readiness (`kubectl -n kube-system get pods -o wide`).
  2. Applied `kubernetes/overlays/aws-dev/` and listed pods, PVC, and NetworkPolicies in `miniflux`.
  3. Attempted to launch an unlabeled pod without hardened `securityContext` in `miniflux` (caught by PSS `restricted`).
  4. Checked RBAC with `kubectl auth can-i get secrets -n miniflux --as=dev-test` and `kubectl auth can-i create pods/exec -n miniflux --as=dev-test`.
- **Expected Result:** `aws-network-policy-agent` running on both nodes, 6 NetworkPolicies applied, PSS `restricted` blocks non-compliant pods, and both `auth can-i` checks return `no`.
- **Actual Result (PASS — full live `nc` deny timeout and Miniflux readiness verified 2026-12-29):**
  - **VPC CNI NetworkPolicy Agent (PASS):**
    ```text
    aws-node-6knps   2/2   Running   0   74m   10.10.31.238   ip-10-10-31-238.ec2.internal
    aws-node-dt9ql   2/2   Running   0   74m   10.10.46.96    ip-10-10-46-96.ec2.internal
    - --enable-network-policy=true
    image: 602401143452.dkr.ecr.us-east-1.amazonaws.com/amazon/aws-network-policy-agent:v1.6.1-eksbuild.1
    ```
  - **NetworkPolicies Applied (6/6):** `allow-dns-egress`, `default-deny-all`, `miniflux-migrate-egress`, `miniflux-scheduler-egress`, `miniflux-web-egress`, `postgres-allow-ingress`.
  - **Live VPC CNI eBPF NetworkPolicy Deny Test (PASS — 2026-12-29):**
    Launched an unlabeled PSS-restricted pod (`netpol-deny-test`, `postgres:17.12-alpine`) in `miniflux` running `nc -zv -w 5 postgres 5432; echo EXIT=$?`:
    ```text
    nc: postgres (10.10.42.45:5432): Operation timed out
    EXIT=1
    ```
    Meanwhile labeled Miniflux pods (`miniflux-migrate`, `miniflux-web` 2/2, `miniflux-scheduler` 1/1) connected to `postgres:5432` normally and ran `Ready`.
  - **Pod Security Standards `restricted` Enforcement (PASS):**
    ```text
    Error from server (Forbidden): pods "netpol-deny-test" is forbidden: violates PodSecurity "restricted:latest":
    allowPrivilegeEscalation != false, unrestricted capabilities, runAsNonRoot != true, seccompProfile
    ```
  - **RBAC Isolation (PASS):**
    - `kubectl auth can-i get secrets -n miniflux --as=dev-test` -> `no`
    - `kubectl auth can-i create pods/exec -n miniflux --as=dev-test` -> `no`
- **Analysis:** VPC CNI eBPF network policy enforcement, PSS `restricted`, and RBAC isolation are all live and verified on EKS with both positive (labeled Miniflux -> Postgres) and negative (unlabeled pod -> Postgres timeout) proofs.
- **Remediation:** Switched live probe commands to heredoc YAML manifests to avoid copy-paste wrap errors.
- **Retest:** 2026-12-29 — full `nc -zv -w 5 postgres 5432` deny timeout (`EXIT=1`), VPC CNI agent, PSS `restricted`, RBAC, and Miniflux 2/2 web + 1/1 scheduler readiness verified live.
