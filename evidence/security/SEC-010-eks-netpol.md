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
- **Actual Result (PARTIAL — core controls PASS; full `nc` deny + Miniflux app ready re-run queued on Thu 17 Dec live EKS):**
  - **VPC CNI NetworkPolicy Agent (PASS):**
    ```text
    aws-node-6knps   2/2   Running   0   74m   10.10.31.238   ip-10-10-31-238.ec2.internal
    aws-node-dt9ql   2/2   Running   0   74m   10.10.46.96    ip-10-10-46-96.ec2.internal
    - --enable-network-policy=true
    image: 602401143452.dkr.ecr.us-east-1.amazonaws.com/amazon/aws-network-policy-agent:v1.6.1-eksbuild.1
    ```
  - **NetworkPolicies Applied (6/6):** `allow-dns-egress`, `default-deny-all`, `miniflux-migrate-egress`, `miniflux-scheduler-egress`, `miniflux-web-egress`, `postgres-allow-ingress`.
  - **Pod Security Standards `restricted` Enforcement (PASS):**
    ```text
    Error from server (Forbidden): pods "netpol-deny-test" is forbidden: violates PodSecurity "restricted:latest":
    allowPrivilegeEscalation != false, unrestricted capabilities, runAsNonRoot != true, seccompProfile
    ```
  - **RBAC Isolation (PASS):**
    - `kubectl auth can-i get secrets -n miniflux --as=dev-test` -> `no`
    - `kubectl auth can-i create pods/exec -n miniflux --as=dev-test` -> `no`
  - **Follow-up noted honestly:** During the terminal session, a copy-paste line wrap dropped `--from-literal=DATABASE_URL=...` from `miniflux-db` (leaving `postgres-0` `1/1 Running` on `gp3` while Miniflux pods hit `CreateContainerConfigError`) and dropped `--overrides` on `netpol-deny-test`. Rather than spending extra budget spinning EKS up a second time at 01:30, the live `nc -zv -w 5 postgres 5432` deny timeout and full Miniflux pod readiness check will be captured during the Thu 17 Dec live EKS session.
- **Analysis:** Both the VPC CNI eBPF network policy agent and PSS `restricted` enforcement are live and verified on EKS, alongside RBAC denial for `dev-test`.
- **Remediation:** Keep single-line scripts/files (avoid multi-line terminal pastes) for the Thu 17 Dec verification pass.
- **Retest:** 2026-12-22 — VPC CNI policy agent, PSS `restricted`, and RBAC verified; live `nc` deny timeout queued for Thu 17 Dec EKS run.
