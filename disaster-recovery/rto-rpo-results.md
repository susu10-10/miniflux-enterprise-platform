# RTO & RPO Measured Results

Every recovery drill records real measured numbers (with units) backed by an experiment record in `evidence/recovery/`.

| Date (UTC) | Environment | Method | Measured RTO | Measured RPO | Data Lost | Evidence |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `2026-12-11` | Local `kind` (PostgreSQL 17 pod + PVC) | Full PVC delete + `pg_dump -Fc` / `pg_restore` | `131s` | `5m 13s` | `1 test feed added at 13:47:11Z (after backup)` | [REC-001-local-restore.md](../evidence/recovery/REC-001-local-restore.md) |
