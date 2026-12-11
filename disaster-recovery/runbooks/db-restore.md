# Runbook: PostgreSQL Database Restore (Local `kind`)


## 1. When to Use This Runbook

Use this procedure when the Miniflux PostgreSQL database in the `miniflux` namespace suffers the following below:

- Complete PersistentVolumeClaim (`data-postgres-0`) loss or disk corruption.
- Accidental destructive schema or data deletion that cannot be undone cleanly.
- Unrecoverable PostgreSQL startup failure requiring a rebuild from the last known good `pg_dump` archive.

**Do NOT use this runbook** for a single pod crash where `data-postgres-0` is intact—let the `StatefulSet` recreate `postgres-0` automatically (proven in [REC-000-persistence.md](../../evidence/recovery/REC-000-persistence.md)).

---

## 2. Decision Authority

- **Who decides to initiate a restore:** Platform Owner (`success`) / Incident Commander.
- **Before executing destructive steps (`delete statefulset` / `delete pvc`):** Confirm the target backup timestamp (`T_backup`), accept the resulting RPO data-loss window (`T_now - T_backup`), and announce the maintenance/recovery window to affected users.

---

## 3. Prerequisites

- Working `kubectl` context pointing at the target cluster (`kubectl config current-context` → `kind-miniflux`).
- Verified custom-format backup dump (`-Fc`, non-zero bytes) in independent local storage (`~/backups/miniflux-YYYY-MM-DD-HHMM.dump`).
- Existing database credentials Secret (`miniflux-db`) intact in namespace `miniflux` (`kubectl -n miniflux get secret miniflux-db`).
- Integrity verification query present at `disaster-recovery/restore/integrity.sql`.
- *(Optional, recommended before overwriting)* Baseline integrity output from the last backup or safe-restore test.

---

## 4. Expected Duration (Measured RTO)

- **Measured local RTO:** `131s` (~2m 11s to restored DB, integrity verified, and web pods rolled out; `163s` / ~2m 43s including local `port-forward` reconnect), measured in [REC-001-local-restore.md](../../evidence/recovery/REC-001-local-restore.md).
- **Budgeted window:** 5 minutes for local `kind` (`844K` dump); scale linearly for larger databases.

---

## 5. Step-by-Step Restore Procedure

Set target variables and record recovery start time (`T0`):

```bash
export DUMP_FILE="${HOME}/backups/<miniflux-YYYY-MM-DD-HHMM.dump>"
T0_UTC="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
T0_EPOCH="$(date +%s)"
echo "Restore started at T0=${T0_UTC} using ${DUMP_FILE}"
ls -lh "${DUMP_FILE}"
```

### Step 1: Remove the damaged PostgreSQL StatefulSet and PVC
*(Skip if the StatefulSet and PVC are already absent.)*

```bash
kubectl -n miniflux delete statefulset postgres
kubectl -n miniflux delete pvc data-postgres-0
```

### Step 2: Recreate PostgreSQL with a fresh empty database
Apply **only** `kubernetes/base/postgres.yaml` (do **not** run `kubectl apply -k`, which would also trigger `migrate-job` and pre-create empty tables before `pg_restore` runs):

```bash
kubectl -n miniflux apply -f kubernetes/base/postgres.yaml
kubectl -n miniflux rollout status statefulset/postgres --timeout=180s
```

### Step 3: Restore the dump into the empty `miniflux` database
Use `--no-owner --no-acl` to avoid role/ownership conflicts across rebuilt instances:

```bash
kubectl -n miniflux exec -i postgres-0 -- \
  pg_restore -U miniflux -d miniflux --no-owner --no-acl < "${DUMP_FILE}"
```

### Step 4: Restart Miniflux workloads to reset database connections

```bash
kubectl -n miniflux rollout restart deploy/miniflux-web deploy/miniflux-scheduler
kubectl -n miniflux rollout status deploy/miniflux-web --timeout=120s
kubectl -n miniflux rollout status deploy/miniflux-scheduler --timeout=120s
```

---

## 6. Verification

1. **Run the integrity check** and compare against your baseline (if available):
   ```bash
   kubectl -n miniflux exec -i postgres-0 -- \
     psql -U miniflux -d miniflux -tA < disaster-recovery/restore/integrity.sql > /tmp/post-restore.txt
   cat /tmp/post-restore.txt
   # If baseline.txt exists from the backup:
   # diff -u /tmp/baseline.txt /tmp/post-restore.txt && echo "DIFF_EMPTY_OK"
   ```
2. **Verify application health** *(restart `kubectl -n miniflux port-forward svc/miniflux-web 8080:8080` first, because restarting `miniflux-web` drops any prior port-forward)*:
   ```bash
   curl -i http://localhost:8080/healthcheck
   # Expected: HTTP/1.1 200 OK with body "OK"
   ```
3. **Spot-check the UI:** Open `http://localhost:8080`, log in, and confirm feeds and entries render normally.
4. **Record completion time (`T1`) and actual RTO:**
   ```bash
   T1_UTC="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
   T1_EPOCH="$(date +%s)"
   echo "Restore verified at T1=${T1_UTC} | RTO=$((T1_EPOCH - T0_EPOCH))s"
   ```

---

## 7. What to Do If the Restore Fails

| Failure Symptom | Likely Cause | Recovery Action |
| :--- | :--- | :--- |
| `pg_restore` errors with `relation "..." already exists` | Target DB already contains schema (e.g., `migrate-job` ran before restore). | Re-run with `--clean --if-exists`, or drop & recreate the `miniflux` DB first (`dropdb` / `createdb` — note: scale web/scheduler to 0 first so no active sessions block `dropdb`). |
| `pg_restore` errors on role/owner permissions | `--no-owner --no-acl` omitted. | Re-run with `--no-owner --no-acl`. |
| `pg_restore` fails with `input file appears to be truncated` / invalid archive | Backup file is corrupt or incomplete. | Do not overwrite further; select the next most recent non-empty `.dump` in `~/backups/`, verify with `pg_restore --list <file> >/dev/null`, and retry from Step 2. |
| `/healthcheck` still returns `503 Database Connection Error` after restore | Stale connection pool or `port-forward` pointing to terminated pod. | Re-run `kubectl -n miniflux rollout restart deploy/miniflux-web`, restart `port-forward`, and check `kubectl -n miniflux logs deploy/miniflux-web --tail=50`. |
| `postgres-0` stuck in `Pending` | PVC failed to bind. | Check `kubectl -n miniflux describe pvc data-postgres-0` and `kubectl get storageclass`. |

If all local dumps fail verification, declare a data-loss incident, halt further destructive actions, preserve pod logs/PVC state, and escalate per the incident escalation process (`docs/escalation-matrix.md`, added in Phase 5).

---

## 8. Post-Restore Actions

1. Take a fresh verified backup once service stability is confirmed (`./disaster-recovery/backup/backup.sh`).
2. Record measured RTO, RPO, and any data lost in [rto-rpo-results.md](../rto-rpo-results.md).
3. File an incident/drill record in `evidence/recovery/` (or `incidents/postmortems/` for an unplanned outage).
