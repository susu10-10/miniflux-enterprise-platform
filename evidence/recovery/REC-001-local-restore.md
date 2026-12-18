# REC-001 — Local PostgreSQL Full Disk Loss & Restore Drill

- **Experiment ID:** REC-001
- **Date (UTC):** `2026-12-11T13:58:54Z`
- **Objective:** To prove Miniflux can recover from losing both the PostgreSQL StatefulSet and its PVC (`data-postgres-0`) using a separate `pg_dump` backup, with integrity checked and RTO/RPO measured.
- **Hypothesis:** Deleting `statefulset/postgres` and `pvc/data-postgres-0` takes Miniflux down and wipes the database disk. Recreating PostgreSQL, restoring the dump with `pg_restore --no-owner --no-acl`, and restarting Miniflux should bring back the exact baseline data (empty `diff`), while any feed added after the backup stays lost.
- **Environment:** Local `kind` cluster (`miniflux`, Kubernetes `v1.36.4`, 2 nodes), namespace `miniflux`, using `postgres:17.12-alpine` and `miniflux/miniflux:2.3.6`, with backups stored outside the repo in `~/backups/`.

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

```mermaid
flowchart LR
    TB["T_backup (13:43:03Z) pg_dump 844K"] -- "RPO window: 5m 13s" --> F6["6th feed added (13:47:11Z, lost)"]
    F6 --> T0["T0 (13:48:16Z) Delete StatefulSet + PVC"]
    T0 -- "RTO: 131s" --> RES["Apply postgres.yaml + pg_restore + restart"]
    RES --> T1["T1 (13:50:27Z) Empty diff + HTTP 200 OK"]
```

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

- `REC-000` only proved that data survives a pod delete while the PVC stays intact. This drill wiped the PVC completely and proved we can actually restore consistent data from a separate backup file.
- The 6th feed was lost because it was added after the backup was taken. That gap shows why RPO matters: anything written after the last good backup is lost during a full restore.
- Re-applying `postgres.yaml` by itself kept the recovery focused on the database. Miniflux itself was fine and only needed the database back. Running `kubectl apply -k` mid-restore would also run `migrate-job.yaml`, which creates empty tables before `pg_restore` runs and causes `relation already exists` errors.
- On managed RDS or Azure PostgreSQL Flexible Server, Point-in-Time Recovery (PITR) lets us restore to a specific minute before the failure, cutting data loss much further than manual dumps.




---

## Remediation

`None`

---

## Retest

- **Date (UTC):** `2026-12-11T13:58:54Z`
- **Result:** `N/A — passed on first run`
