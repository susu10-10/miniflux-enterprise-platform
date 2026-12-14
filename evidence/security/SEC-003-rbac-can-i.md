# SEC-003 — Least-Privilege RBAC Verification

- **Experiment ID:** SEC-003
- **Date (UTC):** 2026-12-14
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`)
- **Objective:** Enforce namespace-scoped least-privilege RBAC for a read-only `developer` Role bound to user `dev-test`, with zero Secret or `pods/exec` access, and verify workload ServiceAccounts hold no API permissions.
- **Hypothesis:** `dev-test` can `get/list/watch` pods, `pods/log`, services, and deployments in `miniflux`, cannot read Secrets or exec into pods, and `miniflux-web-sa` cannot read Secrets or pods.
- **Test:** Applied `kubernetes/policies/rbac.yaml` via Kustomize and ran `kubectl auth can-i` impersonation checks for both `dev-test` and `system:serviceaccount:miniflux:miniflux-web-sa`.
- **Expected:** `get pods` = `yes`, `get pods/log` = `yes`, `get deployments` = `yes`, `get services` = `yes`; `get secrets` = `no`, `create pods/exec` = `no`; `miniflux-web-sa` `list secrets` / `get pods` = `no`.
- **Actual:** PASS — all positive and negative impersonation checks matched expected permissions.
- **Analysis:** Scoped the `Role` and `RoleBinding` strictly to namespace `miniflux`, split core (`""`) and `apps` API groups explicitly, included `pods/log` without `pods/exec` or `secrets`, and removed an initial over-broad `miniflux-web-sa` subject binding during review so app pods retain zero Kubernetes API permissions.
- **Remediation:** Removed `ServiceAccount: miniflux-web-sa` from `developer-binding` `subjects:` during review before recording final proof.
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
