# SEC-004 — Kyverno Admission Control Enforcement (Mandatory Gate 2)

- **Experiment ID:** SEC-004
- **Date (UTC):** 2026-12-14
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, Kyverno chart `3.10.0` / app `v1.20.0` in namespace `security`)
- **Objective:** To prove **Mandatory Gate 2** — that an admission controller actively blocks bad pods (`:latest` tag, missing CPU/memory limits, or unapproved image registry) inside the `miniflux` namespace.
- **Hypothesis:** Applying 3 `NamespacedValidatingPolicy` (`policies.kyverno.io/v1`) policies in `Deny` mode should leave the existing Miniflux and PostgreSQL pods running while rejecting a test pod that uses `nginx:latest` with no resource limits.
- **Test:** Applied `disallow-latest-tag`, `require-requests-limits`, and `restrict-image-registries` via `kubectl apply -k kubernetes/overlays/local/`, then tried to create a Pod Security `restricted`-compliant pod running `nginx:latest` without resource limits.
- **Expected:** Kyverno rejects the pod with all 3 policy messages, logs a `PolicyViolation` event, and `/healthcheck` still returns `OK`.
- **Actual:** PASS — `nvpol.validate.kyverno.svc-fail` denied `bad-latest` on all 3 policies, logged the `PolicyViolation` event, and `/healthcheck` stayed `OK`.
- **Analysis:** Using `NamespacedValidatingPolicy` (`policies.kyverno.io/v1`) enforces these rules inside `miniflux` without interfering with `kube-system` or `monitoring`. It also closes the gap where someone with cluster access could bypass CI and run `kubectl apply` directly.
- **Remediation:** Removed the unused `pods/ephemeralcontainers` rule from `matchConstraints` so the policy reported `READY: true` alongside `WebhookConfigured: True`.
- **Retest:** N/A (admission denial passed on first run)

## Evidence

```text
$ kubectl -n miniflux apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: bad-latest
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 65534
    seccompProfile:
      type: RuntimeDefault
  containers:
  - name: nginx
    image: nginx:latest
    securityContext:
      allowPrivilegeEscalation: false
      capabilities:
        drop: ["ALL"]
EOF
Error from server: error when creating "STDIN": admission webhook "nvpol.validate.kyverno.svc-fail" denied the request: Policy require-requests-limits failed: CPU and memory requests and limits are required for all containers.; Policy restrict-image-registries failed: Image must come from an approved repository (miniflux/* or postgres).; Policy disallow-latest-tag failed: Using a mutable image tag e.g. 'latest' is not allowed.

$ kubectl -n miniflux describe namespacedvalidatingpolicy disallow-latest-tag | tail -n 3
Events:
  Type     Reason           Age   From               Message
  ----     ------           ----  ----               -------
  Warning  PolicyViolation  105s  kyverno-admission  Pod miniflux/bad-latest: [validation] fail (blocked); Using a mutable image tag e.g. 'latest' is not allowed.

$ curl -s http://localhost:8080/healthcheck   # via svc/miniflux-web port-forward
OK
```
