# SEC-001 — Pod Security Admission (`restricted`)

- **Experiment ID:** SEC-001
- **Date (UTC):** 2026-12-12 18:10 UTC
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, 2 nodes)
- **Objective:** To turn on Kubernetes Pod Security Standard `restricted` in the `miniflux` namespace after locking down every workload (non-root `securityContext`, read-only root filesystem, dedicated ServiceAccounts with token automount off, and a PDB).
- **Hypothesis:** The locked-down Miniflux and PostgreSQL pods should pass `enforce=restricted` with zero warnings and keep running normally, while an unhardened pod (`nginx:1.27`) gets rejected at admission.
- **Test:** Ran a server-side dry-run check first, applied `enforce=restricted` via `kubernetes/base/namespaces.yaml`, checked the pods, PDB, and `/healthcheck`, and tried creating an unhardened `nginx:1.27` pod.
- **Expected:** 0 dry-run warnings, `enforce=restricted` active on the namespace, all pods `Running`, PDB `ALLOWED DISRUPTIONS=1`, `/healthcheck` = `OK`, and `pss-test` blocked with `Forbidden`.
- **Actual:** PASS — 0 dry-run warnings, `enforce=restricted` active, all 4 workloads `Running`, PDB `ALLOWED DISRUPTIONS=1`, `/healthcheck` = `OK`, and `pss-test` rejected on all 4 `restricted` rules.
- **Analysis:** Every pod now runs as non-root with dropped capabilities, `RuntimeDefault` seccomp, a read-only root filesystem (with small `emptyDir` scratch mounts), and a dedicated ServiceAccount without a mounted token. Because of that, turning on `enforce=restricted` blocks unsafe pods at the API server without breaking Miniflux.
- **Remediation:** None
- **Retest:** N/A (passed on first run)

## Evidence

```text
$ kubectl label --dry-run=server --overwrite ns miniflux pod-security.kubernetes.io/enforce=restricted
namespace/miniflux labeled (server dry run)

$ kubectl get ns miniflux --show-labels
NAME       STATUS   AGE    LABELS
miniflux   Active   4d9h   kubernetes.io/metadata.name=miniflux,pod-security.kubernetes.io/audit=restricted,pod-security.kubernetes.io/enforce=restricted,pod-security.kubernetes.io/warn=restricted

$ kubectl -n miniflux get pods,pdb
NAME                                    READY   STATUS    RESTARTS      AGE
pod/miniflux-scheduler-5b447544-vtp9z   1/1     Running   3 (70m ago)   70m
pod/miniflux-web-56fc6955b5-tgs7b       1/1     Running   3 (70m ago)   70m
pod/miniflux-web-56fc6955b5-zmb9p       1/1     Running   0             69m
pod/postgres-0                          1/1     Running   0             9m43s

NAME                                      MIN AVAILABLE   MAX UNAVAILABLE   ALLOWED DISRUPTIONS   AGE
poddisruptionbudget.policy/miniflux-pdb   1               N/A               1                     6h15m

$ curl -s http://localhost:8080/healthcheck   # via svc/miniflux-web port-forward
OK

$ kubectl -n miniflux run pss-test --image=nginx:1.27 --restart=Never --dry-run=server
Error from server (Forbidden): pods "pss-test" is forbidden: violates PodSecurity "restricted:latest": allowPrivilegeEscalation != false (container "pss-test" must set securityContext.allowPrivilegeEscalation=false), unrestricted capabilities (container "pss-test" must set securityContext.capabilities.drop=["ALL"]), runAsNonRoot != true (pod or container "pss-test" must set securityContext.runAsNonRoot=true), seccompProfile (pod or container "pss-test" must set securityContext.seccompProfile.type to "RuntimeDefault" or "Localhost")
```
