# SEC-013: External Secrets Operator Pod Identity Chain (Positive and Negative Proof)

- **Experiment ID:** SEC-013
- **Objective:** To prove External Secrets Operator (ESO) reads the RDS-managed AWS Secrets Manager password via EKS Pod Identity with no static keys, renders `DATABASE_URL` safely with `urlquery` and `sslmode=require`, and gets denied when trying to read any other secret in the account.
- **Hypothesis:** `ExternalSecret/miniflux-db` reaches `SecretSynced` because `/miniflux/miniflux-dev-eso-secrets-read` allows `secretsmanager:GetSecretValue` on the single RDS secret ARN, while a second `ExternalSecret` requesting an unrelated secret (`npfhq/zabbix`) fails with `AccessDeniedException`.
- **Environment:** EKS `miniflux-dev` (`1.36`, `us-east-1`), External Secrets Operator `2.15.0`, EKS Pod Identity association `a-ie8g7rlgbwdmksyma` (`external-secrets/external-secrets` -> `/miniflux/miniflux-dev-eso-secrets-read`), date `2026-12-29`.
- **Test:**
  1. Installed ESO `2.15.0` in namespace `external-secrets`.
  2. Applied `kubernetes/overlays/aws-dev/secretstore.yaml` (`SecretStore/aws-secretsmanager` in `miniflux`, `region: us-east-1`, no static credentials).
  3. Rendered and applied `kubernetes/overlays/aws-dev/externalsecret-miniflux-db.yaml.tmpl` pointing at the live RDS endpoint and RDS-managed secret ARN.
  4. Verified `SecretStore` status, `ExternalSecret` status, and redacted `DATABASE_URL` format.
  5. Applied a negative test `ExternalSecret` (`eso-denied-test`) requesting `npfhq/zabbix`, inspected status and controller logs, then deleted `eso-denied-test`.
- **Expected Result:** `miniflux-db` syncs with `sslmode=require`; `eso-denied-test` fails with `SecretSyncedError` and AWS `AccessDeniedException`.
- **Actual Result (PASS):**
  - Positive proof:
    ```text
    NAME                                                 AGE   STATUS   CAPABILITIES   READY
    secretstore.external-secrets.io/aws-secretsmanager   69s   Valid    ReadWrite      True

    NAME                                             STORETYPE     STORE                REFRESH INTERVAL   STATUS         READY   LAST SYNC
    externalsecret.external-secrets.io/miniflux-db   SecretStore   aws-secretsmanager   1h                 SecretSynced   True    66s

    postgres://miniflux:<REDACTED>@miniflux-dev-postgres.ckpeugk2c41w.us-east-1.rds.amazonaws.com:5432/miniflux?sslmode=require
    ```
  - Negative proof (`eso-denied-test` requesting `npfhq/zabbix`):
    ```text
    NAME              STORETYPE     STORE                REFRESH INTERVAL   STATUS              READY
    eso-denied-test   SecretStore   aws-secretsmanager   1h                 SecretSyncedError   False
    ```
    ESO controller log (redacted):
    ```text
    api error AccessDeniedException: User: arn:aws:sts::<AWS_ACCOUNT_ID>:assumed-role/miniflux-dev-eso-secrets-read/eks-miniflux-d-external-s-f7a9c9ba-4704-4739-a8a7-d18018ecdc8e is not authorized to perform: secretsmanager:GetSecretValue on resource: npfhq/zabbix because no identity-based policy allows the secretsmanager:GetSecretValue action
    ```
- **Analysis:** Scoping the ESO Pod Identity inline policy to `[module.postgres.db_master_user_secret_arn]` instead of a wildcard keeps one compromised namespace or manifest from pulling unrelated secrets in the same AWS account. Using `urlquery` inside the Go template prevents special characters in RDS-generated passwords from breaking the Postgres URI.
- **Remediation:** None required.
- **Retest:** 2026-12-29 (both positive and negative proofs verified live on `miniflux-dev`).
