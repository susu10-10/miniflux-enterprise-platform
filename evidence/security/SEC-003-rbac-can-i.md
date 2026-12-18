# SEC-003 — Least-Privilege RBAC Verification

- **Experiment ID:** SEC-003
- **Date (UTC):** 2026-12-14
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`)
- **Objective:** To give a test developer (`dev-test`) read-only access inside the `miniflux` namespace with no Secrets or `pods/exec` access, and confirm workload ServiceAccounts have no Kubernetes API permissions.
- **Hypothesis:** `dev-test` should be able to `get`, `list`, and `watch` pods, `pods/log`, services, and deployments in `miniflux`, but be blocked from reading Secrets or running `pods/exec`. `miniflux-web-sa` should be blocked from reading Secrets or pods.
- **Test:** Applied `kubernetes/policies/rbac.yaml` via Kustomize and ran `kubectl auth can-i` impersonation checks for `dev-test` and `system:serviceaccount:miniflux:miniflux-web-sa`.
- **Expected:** `get pods`, `get pods/log`, `get deployments`, and `get services` return `yes`. `get secrets`, `create pods/exec`, and both `miniflux-web-sa` checks return `no`.
- **Actual:** PASS — every positive and negative check matched.
- **Analysis:** The `Role` and `RoleBinding` are scoped only to `miniflux`, with core (`""`) and `apps` groups listed separately. Adding `pods/log` lets a developer read logs without getting `pods/exec` or `secrets`. During review, I also removed `miniflux-web-sa` from `developer-binding` so the web pods have no API permissions.
- **Remediation:** Removed `ServiceAccount: miniflux-web-sa` from `developer-binding` before recording the final checks.
- **Retest:** 2026-12-14 — PASS

## Evidence

```text
$ kubectl auth can-i get pods -n miniflux --as=dev-test
yes
$ kubectl auth can-i get pods/log -n miniflux --as=dev-test
yes
$ kubectl auth can-i get deployments -n miniflux --as=dev-test
yes
$ kubectl auth can-i get services -n miniflux --as=dev-test
yes
$ kubectl auth can-i get secrets -n miniflux --as=dev-test
no
$ kubectl auth can-i create pods/exec -n miniflux --as=dev-test
no
$ kubectl auth can-i list secrets -n miniflux --as=system:serviceaccount:miniflux:miniflux-web-sa
no
$ kubectl auth can-i get pods -n miniflux --as=system:serviceaccount:miniflux:miniflux-web-sa
no
```
