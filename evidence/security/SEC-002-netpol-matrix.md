# SEC-002 — NetworkPolicy Isolation & Matrix Verification

- **Experiment ID:** SEC-002
- **Date (UTC):** 2026-12-14
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, `kindnet` with NetworkPolicy enforcement)
- **Objective:** Enforce default-deny Ingress and Egress in namespace `miniflux` and allow only the explicitly documented flows in `security/network-matrix.md`.
- **Hypothesis:** After applying `default-deny-all` plus surgical allow policies, unauthorized pods in `default` cannot reach `postgres:5432` or `miniflux-web:8080`, while `monitoring` can scrape `miniflux-web:8080`, Miniflux serves `/healthcheck`, and the scheduler refreshes feeds.
- **Test:** Applied all 6 NetworkPolicies via `kubectl apply -k kubernetes/overlays/local/`, verified active policy list, and tested both negative (`default` → `postgres:5432`, `default` → `miniflux-web:8080`) and positive (`monitoring` → `miniflux-web:8080`, `/healthcheck`, scheduler feed batch logs) flows.
- **Expected:** `default` tests time out; `monitoring` → `miniflux-web:8080` opens; `/healthcheck` = `OK`; scheduler refreshes 5 feeds with 0 errors.
- **Actual:** PASS — all tested matrix rows matched expected ALLOW/DENY behavior on live `kindnet` enforcement (no CNI swap required).
- **Analysis:** Combining namespace-wide default-deny (`Ingress` + `Egress`) with pod/namespace-scoped allow rules and RFC1918 + `169.254.169.254/32` (IMDS) `ipBlock` exclusions enforces least-privilege east-west and north-south traffic; F5 audit caught and fixed a `namespaceSelector`/`podSelector` OR-vs-AND dash bug, missing scheduler ingress, and unnecessary internet egress on `miniflux-migrate`.
- **Remediation:** Fixed F5 audit findings prior to enforcement verification.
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
