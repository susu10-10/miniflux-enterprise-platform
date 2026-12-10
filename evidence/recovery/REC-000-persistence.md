# REC-000 — PostgreSQL Pod Deletion Persistence Drill

- **Experiment ID:** REC-000
- **Date (UTC):** 2026-12-10 21:54 UTC.
- **Objective:** Prove that PostgreSQL data stored on a Kubernetes PersistentVolumeClaim survives deletion and recreation of the `postgres-0` pod with zero entry loss.
- **Hypothesis:** Deleting pod `postgres-0` causes zero data loss. The `StatefulSet` controller recreates `postgres-0` with the same stable network identity, reattaches the existing `Bound` PersistentVolumeClaim (`data-postgres-0`), PostgreSQL recovers cleanly, and the `entries` row count after recovery is equal to (or greater than, if the scheduler fetched new items) the pre-deletion baseline.
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, 2 nodes), namespace `miniflux`, images `postgres:17.12-alpine` and `miniflux/miniflux:2.3.6`.

---

## Test

Exact steps and commands executed:

1. Verify steady-state PVC and pods:

   ```bash
   kubectl -n miniflux get pvc
   kubectl -n miniflux get pods -o wide
   ```

NAME              STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-postgres-0   Bound    pvc-5f53c70d-17d9-4010-b67f-3a4ceac8446c   2Gi        RWO            standard       <unset>                 43h

2. Record baseline `entries` count (`T0`) and feed counts: 137

   ```bash
   kubectl -n miniflux exec postgres-0 -- psql -U miniflux -d miniflux -tAc 'select count(*) from entries;'
   ```

3. Delete the `postgres-0` pod and wait for the StatefulSet to recreate it and pass readiness probes:

   ```bash
   kubectl -n miniflux delete pod postgres-0
   kubectl -n miniflux rollout status statefulset/postgres --timeout=180s
   ```

4. Verify the same PVC remained `Bound` and re-query the `entries` count (`T1`):

   ```bash
   kubectl -n miniflux get pvc
   kubectl -n miniflux exec postgres-0 -- psql -U miniflux -d miniflux -tAc 'select count(*) from entries;'
   ```

5. Verify Miniflux web serves requests after database pod recovery (with `port-forward` active):

   ```bash
   curl -s localhost:8080/healthcheck
   ```

---

## Expected Result

- `data-postgres-0` stays `Bound` to the same `PersistentVolume` throughout pod deletion and recreation.
- `postgres-0` returns to `1/1 Running` (`READY`) with a fresh `AGE`.
- `entries` count at `T1` equals `T0` (or `>= T0` if the scheduler polled during recovery; never lower).
- `curl -s localhost:8080/healthcheck` returns `OK`.

---

## Actual Result

- **Baseline count (`T0`):** `149`
- **Post-recovery count (`T1`):** `149`
- **PVC bound to same volume?** `YES`
- **Healthcheck after recovery:** `OK`
- **Outcome:** `PASS`

---

## Evidence

### 1. Pre-deletion steady state (`T0`)

```text
NAME              STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-postgres-0   Bound    pvc-5f53c70d-17d9-4010-b67f-3a4ceac8446c   2Gi        RWO            standard       <unset>                 43h

```

149

### 2. Pod deletion and recovery

```text
kubectl -n miniflux delete pod postgres-0
    kubectl -n miniflux rollout status statefulset/postgres --timeout=180s
    kubectl -n miniflux get pods -o wide
pod "postgres-0" deleted from miniflux namespace
Waiting for 1 pods to be ready...
partitioned roll out complete: 1 new pods have been updated...
NAME                                 READY   STATUS    RESTARTS   AGE     IP            NODE              NOMINATED NODE   READINESS GATES
miniflux-scheduler-6d6cf89cb-mzrzl   1/1     Running   0          5h35m   10.244.1.16   miniflux-worker   <none>           <none>
miniflux-web-55655894cd-9m2xg        1/1     Running   0          2d      10.244.1.12   miniflux-worker   <none>           <none>
miniflux-web-55655894cd-hjnxp        1/1     Running   0          2d      10.244.1.14   miniflux-worker   <none>           <none>
postgres-0                           1/1     Running   0          22s     10.244.1.18   miniflux-worker   <none>           <none>

```

### 3. Post-recovery verification (`T1`)

```text
kubectl -n miniflux get pvc
    kubectl -n miniflux exec postgres-0 -- psql -U miniflux -d miniflux -tAc 'select count(*) from entries;'

    # Confirm app still answers OK (if port-forward is running)
    curl -s localhost:8080/healthcheck
NAME              STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-postgres-0   Bound    pvc-5f53c70d-17d9-4010-b67f-3a4ceac8446c   2Gi        RWO            standard       <unset>                 2d
149
OK
```

<!-- Optional: if keeping a screenshot, rename image.png to REC-000-baseline-count.png and update the link below, or delete this line -->
<!-- ![PostgreSQL baseline count](REC-000-baseline-count.png) -->

---

## Analysis

- The article survived because the postgres data/disk was a persistent storage service (PVC) that persisted beyond the lifecycle of the pod.

- This test does not prove data durability in the event of a complete data loss of the PVC.

---

## Remediation

`None required (PASSED on the first run).`

---
## Retest

- **Date (UTC):** 2026-12-10 21:54 UTC.
- **Result:** `PASS`
