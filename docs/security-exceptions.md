# Security Exceptions Register

Every suppressed scanner finding requires a documented reason, risk assessment, compensating control, owner, and expiry date.

| Check ID | Tool | Scope | Why Exempted | Residual Risk & Compensating Controls | Owner | Expires On |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `CKV_K8S_21` | Checkov | `kubernetes/base/` | Base manifests intentionally omit `metadata.namespace` so Kustomize overlays inject `namespace: miniflux` cleanly across environments. | Low — `kubernetes/overlays/local/kustomization.yaml` enforces `namespace: miniflux`, and `miniflux` enforces PSS `restricted`. | success | 2027-01-05 |
| `CKV_K8S_40` | Checkov | `kubernetes/base/postgres.yaml` | Official `postgres:17.12-alpine` image runs as non-root UID/GID `70` (not `> 10000`). | Low — container enforces `runAsNonRoot: true`, `allowPrivilegeEscalation: false`, `capabilities.drop: [ALL]`, `RuntimeDefault` seccomp, and `readOnlyRootFilesystem: true`. | success | 2027-01-05 |
| `CKV_K8S_35` | Checkov | `kubernetes/base/` | Local `kind` manifests inject `DATABASE_URL` and `POSTGRES_*` from Kubernetes Secrets via `secretKeyRef` env vars per Week 1 local baseline. | Medium — env vars can appear in process environment dumps; mitigated by non-root pods, `automountServiceAccountToken: false`, RBAC blocking `pods/exec` and `secrets`, and replaced by External Secrets Operator (AWS Secrets Manager / Azure Key Vault) in Weeks 2–3. | success | 2026-12-26 |
| `CKV_K8S_8` | Checkov | `kubernetes/base/miniflux-scheduler.yaml` | Scheduler runs with `DISABLE_HTTP_SERVICE=1` and exposes no HTTP endpoint for a liveness probe. | Low — tracked as a Known Gap in `architecture/threat-model.md`; monitored via pod restart alerts and Miniflux feed-freshness metrics on Day 7. | success | 2027-01-05 |
| `CKV_K8S_9` | Checkov | `kubernetes/base/miniflux-scheduler.yaml` | Scheduler runs with `DISABLE_HTTP_SERVICE=1` and receives no Service traffic (no HTTP readiness probe). | Low — single-replica background worker with `strategy: Recreate`; tracked in `architecture/threat-model.md`. | success | 2027-01-05 |
