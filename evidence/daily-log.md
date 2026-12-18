# Daily log

| Date | What got done | PR | AI note |
|---|---|---|---|
| 5-6 Dec | Repo foundation: layout, secret guard, branch protection, ADRs 001-006, charter, board | #2 | Corrected "single-node kind" to match the plan |
| Day 2 | Set up the local development environment with kind and kubectl | #3 | Ensured all dependencies are properly installed and configured. |
| Day 3| Deleted the postgres stateful, and recreated it to ensure that the pvc disk was persistent. | #4 | Confirmed that the PVC is now properly attached and data is preserved. |
| Day 4 | Conducted a disaster recovery drill to test the RTO and RPO of the system. | #4 | Successfully demonstrated the system's ability to recover from a database loss within the expected timeframes. |
| Mon 14 Dec (run 16-18 Dec) | Production Project #6 board script (`22` issues + fields + 9 review backlog issues), AWS `$100` budget, `infrastructure/bootstrap/aws/` S3 native `.tflock` backend + GitHub OIDC (`/ci/gha-plan`, `/ci/gha-apply` + boundary + immutable `sub`), `aws-whoami.yml`, CI `--require-hashes` + `LICENSE` | #44, #54, #55 | Authored both OIDC trust policies AI-off; closed S3 prefix + IAM `/ci/` escalation + immutable OIDC `sub` traps and verified live pos/neg OIDC runs (`SEC-008b`) |