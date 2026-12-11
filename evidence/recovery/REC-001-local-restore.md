# REC-001 — Local PostgreSQL Full Disk Loss & Restore Drill

- **Experiment ID:** REC-001
- **Date (UTC):** `2026-12-11T13:58:54Z`
- **Objective:** Prove that Miniflux can recover from a complete PostgreSQL StatefulSet and PersistentVolumeClaim (`data-postgres-0`) deletion using an independent `pg_dump` backup, with data integrity verified and RTO/RPO measured.
- **Hypothesis:** Deleting both `statefulset/postgres` and `pvc/data-postgres-0` makes Miniflux unavailable and destroys all database files. Recreating PostgreSQL, restoring the pre-disaster custom-format dump with `pg_restore --no-owner --no-acl`, and restarting the Miniflux pods restores the exact baseline dataset (`diff` empty), while any feed added *after* the backup is lost (quantifying RPO).
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, 2 nodes), namespace `miniflux`, images `postgres:17.12-alpine` and `miniflux/miniflux:2.3.6`, independent backup storage at `~/backups/`.

---

## Test

### Phase A — Backup & Safe Restore Verification (Non-Destructive)

1. Take a custom-format backup and record its UTC timestamp (`T_backup`):
   ```bash
   ./disaster-recovery/backup/backup.sh
   ```
2. Capture the baseline integrity counts (`baseline.txt`):
   ```bash
   kubectl -n miniflux exec -i postgres-0 -- psql -U miniflux -d miniflux -tA < disaster-recovery/restore/integrity.sql > /tmp/baseline.txt
   cat /tmp/baseline.txt
   ```
3. Restore the dump into a temporary sibling database (`miniflux_restore`) and diff against `baseline.txt`:
   ```bash
   kubectl -n miniflux exec postgres-0 -- createdb -U miniflux miniflux_restore
   kubectl -n miniflux exec -i postgres-0 -- pg_restore -U miniflux -d miniflux_restore --no-owner --no-acl < ~/backups/<DUMP_FILE>.dump
   kubectl -n miniflux exec -i postgres-0 -- psql -U miniflux -d miniflux_restore -tA < disaster-recovery/restore/integrity.sql > /tmp/restore.txt
   diff -u /tmp/baseline.txt /tmp/restore.txt
   ```

### Phase B — Known RPO Gap

4. Add 1 new public security feed in the Miniflux UI (`http://localhost:8080`) after the backup and note the UTC time (`T_rpo_feed`).

### Phase C — Timed Disaster Drill (`T0` → `T1`)

5. Record `T0` (UTC & epoch), then delete PostgreSQL and its PVC:
   ```bash
   T0_UTC="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
   T0_EPOCH="$(date +%s)"
   kubectl -n miniflux delete statefulset postgres
   kubectl -n miniflux delete pvc data-postgres-0
   ```
6. Confirm Miniflux fails (`/healthcheck` errors or UI shows database error) and capture screenshot (`evidence/recovery/REC-001-app-down.png`).
7. Re-apply **only** `kubernetes/base/postgres.yaml` (so an empty `miniflux` DB comes up without running `migrate-job`) and wait for readiness:
   ```bash
   kubectl -n miniflux apply -f kubernetes/base/postgres.yaml
   kubectl -n miniflux rollout status statefulset/postgres --timeout=180s
   ```
8. Restore the dump into `miniflux` and restart Miniflux workloads:
   ```bash
   kubectl -n miniflux exec -i postgres-0 -- pg_restore -U miniflux -d miniflux --no-owner --no-acl < ~/backups/<DUMP_FILE>.dump
   kubectl -n miniflux rollout restart deploy/miniflux-web deploy/miniflux-scheduler
   kubectl -n miniflux rollout status deploy/miniflux-web --timeout=120s
   ```
9. Run `integrity.sql`, diff against `baseline.txt`, confirm `/healthcheck` returns `OK`, and record `T1`:
   ```bash
   kubectl -n miniflux exec -i postgres-0 -- psql -U miniflux -d miniflux -tA < disaster-recovery/restore/integrity.sql > /tmp/post-drill.txt
   diff -u /tmp/baseline.txt /tmp/post-drill.txt
   curl -s localhost:8080/healthcheck
   T1_UTC="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
   T1_EPOCH="$(date +%s)"
   echo "RTO: $((T1_EPOCH - T0_EPOCH))s"
   ```

---

## Expected Result

- Safe restore `diff -u /tmp/baseline.txt /tmp/restore.txt` prints nothing (exit code `0`).
- After deleting `statefulset/postgres` and `pvc/data-postgres-0`, Miniflux fails health/UI requests.
- After restoring the dump and restarting web pods, `diff -u /tmp/baseline.txt /tmp/post-drill.txt` prints nothing (exit code `0`), `/healthcheck` returns `OK`, and the 6th feed added after the backup is absent (matching the measured RPO window).

---

## Actual Result

- **Backup timestamp (`T_backup`):** `2026-12-11T13:43:03Z`
- **Backup file & size:** `miniflux-2026-12-11-1343.dump — 844K (1s)`
- **Safe-restore `diff` empty?** `YES (DIFF_EMPTY_OK)`
- **Disaster start (`T0`):** `2026-12-11T13:48:16Z`
- **Service restored & verified (`T1`):** `2026-12-11T13:50:27Z`
- **Measured RTO (`T1 - T0`):** `131s (2m 11s to verified DB + pod rollout; 163s / 2m 43s including local port-forward reconnect)`
- **Measured RPO (`T0 - T_backup`):** `5m 13s (313s) — 1 test feed added at 2026-12-11T13:47:11Z was lost as expected`
- **Post-drill `diff` empty & `/healthcheck` = `OK`?** `YES`
- **Outcome:** `PASS`

---

## Evidence

### 1. Backup output & baseline `integrity.sql`

```text
==> Starting PostgreSQL backup at 2026-12-11T13:43:03Z...
==> Target file: /home/suu/backups/miniflux-2026-12-11-1343.dump
==> Backup succeeded.
    Timestamp (UTC): 2026-12-11T13:43:03Z
    File:            /home/suu/backups/miniflux-2026-12-11-1343.dump
    Size:            844K
    Duration:        1s


    cat /tmp/baseline.txt
categories|1
entries|158
entries_max_id|158
feeds|5
users|1
```

### 2. Safe-restore verification (`miniflux_restore`)

```text

categories|1
entries|158
entries_max_id|158
feeds|5
users|1

DIFF_EMPTY_OK
```

### 3. Outage confirmation (after deleting StatefulSet + PVC)

```text
HTTP/1.1 503 Service Unavailable
Content-Type: text/plain; charset=utf-8
X-Content-Type-Options: nosniff
Date: Fri, 11 Dec 2026 13:48:29 GMT
Content-Length: 26

Database Connection Error
```
![Miniflux outage during database PVC loss](REC-001-app-down.png)

### 4. Post-drill restore & integrity verification

```text
categories|1
entries|158
entries_max_id|158
feeds|5
users|1

DIFF_EMPTY_OK

HTTP/1.1 200 OK
Date: Fri, 11 Dec 2026 13:50:59 GMT
Content-Length: 2
Content-Type: text/plain; charset=utf-8
```

---

## Analysis

- This drill was able to prove that in REC-000, when the database was lost, the application was not able to recover from the backup. because the pvc was persistent, and there no loss on the disk. but in this drill, we were able to demonstrate that the application could recover from a backup, and that the data was consistent.

- The 6th feed was lost, because of the happened after the last good or known backup was taken and tested, so any addittion after that could not be recovered. RPO is how much data are we allowed to lose and safe guard. 

- Reapplying postgres alone, was purely for isolatation, and separation of concern. it was the pods that needed recreation, and not the entire application. (miniflux web only needed a connection to the database. and its application was perfectly fine, just that it was unable to fetch user data from it). so focusing on the database and restoring the data to the last known good backup for the main task at hand, and also apply -k would also run migrate-job.yaml, creating empty tables before pg_restore runs and causing relation already exists errors. 

- In a managed RDS or Azure Flexible Server environment, Point-in-Time Recovery (PITR) would allow for more granular recovery options (down to minutes), which can potentially reducing the impact of data loss and improving the RPO to seconds.




---

## Remediation

`None`

---

## Retest

- **Date (UTC):** `2026-12-11T13:58:54Z`
- **Result:** `N/A — passed on first run`
