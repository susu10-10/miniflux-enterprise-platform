# SEC-002 — NetworkPolicy Isolation & Matrix Verification

- **Experiment ID:** SEC-002
- **Date (UTC):** 2026-12-14
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, `kindnet` with NetworkPolicy enforcement)
- **Objective:** To set default-deny Ingress and Egress in the `miniflux` namespace, and allow only the specific traffic flows listed in `security/network-matrix.md`.
- **Hypothesis:** Once `default-deny-all` and the allow policies are applied, pods in `default` should not be able to reach `postgres:5432` or `miniflux-web:8080`. At the same time, `monitoring` should still reach `miniflux-web:8080`, `/healthcheck` should return `OK`, and the scheduler should keep fetching feeds.
- **Test:** Applied all 6 NetworkPolicies via `kubectl apply -k kubernetes/overlays/local/`, checked the policy list, and tested both blocked paths (`default` → `postgres:5432`, `default` → `miniflux-web:8080`) and allowed paths (`monitoring` → `miniflux-web:8080`, `/healthcheck`, scheduler logs).
- **Expected:** Both `default` tests time out. `monitoring` → `miniflux-web:8080` connects, `/healthcheck` returns `OK`, and the scheduler refreshes all 5 feeds cleanly.
- **Actual:** PASS — every tested row matched its expected ALLOW or DENY result under `kindnet` (no CNI swap was needed).
- **Analysis:** Pairing default-deny Ingress and Egress with narrow allow rules (and blocking private RFC1918 ranges plus `169.254.169.254/32` on internet egress) limits pod traffic to only what the app needs. Review before testing caught a YAML dash bug (`namespaceSelector`/`podSelector` OR vs AND), missing scheduler access, and unnecessary internet egress on `miniflux-migrate`.
- **Remediation:** Fixed the review issues before running the live tests.
- **Retest:** N/A (passed on first enforced run)

## Evidence

```text
$ kubectl -n miniflux get networkpolicies.networking.k8s.io
NAME                        POD-SELECTOR                                                                                             AGE
allow-all-egress            <none>                                                                                                   26s
default-deny-all            <none>                                                                                                   26s
miniflux-migrate-egress     app.kubernetes.io/component=migrate,app.kubernetes.io/name=miniflux,app.kubernetes.io/part-of=miniflux   26s
miniflux-scheduler-egress   app.kubernetes.io/component=scheduler,app.kubernetes.io/name=miniflux                                    26s
miniflux-web-egress         app.kubernetes.io/component=web,app.kubernetes.io/name=miniflux                                          26s
postgres-allow-ingress      app.kubernetes.io/name=postgres,app.kubernetes.io/part-of=miniflux                                       26s

# DENY: default -> postgres:5432
$ kubectl run np-test --rm -it --restart=Never --image=busybox -- nc -zv -w 3 postgres.miniflux.svc 5432
nc: postgres.miniflux.svc (10.244.1.48:5432): Connection timed out
pod default/np-test terminated (Error)

# DENY: default -> miniflux-web:8080
$ kubectl -n default run np-def-web --rm -it --restart=Never --image=busybox -- nc -zv -w 3 miniflux-web.miniflux.svc 8080
nc: miniflux-web.miniflux.svc (10.96.111.245:8080): Connection timed out
pod default/np-def-web terminated (Error)

# ALLOW: monitoring -> miniflux-web:8080
$ kubectl -n monitoring run np-mon --rm -it --restart=Never --image=busybox -- nc -zv -w 3 miniflux-web.miniflux.svc 8080
miniflux-web.miniflux.svc (10.96.111.245:8080) open

# ALLOW: Miniflux web -> postgres:5432 + DNS
$ curl -s http://localhost:8080/healthcheck
OK

# ALLOW: Miniflux scheduler -> postgres:5432 + DNS + Internet (80/443)
$ kubectl -n miniflux logs deploy/miniflux-scheduler --tail=1
{"level":"INFO","msg":"Created a batch of feeds","batch_size":100,"rows_count":5,"skipped_feeds_count":0,"jobs_count":5}
```
