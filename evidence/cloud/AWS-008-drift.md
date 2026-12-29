# AWS-008: Scheduled and Manual Terraform Drift Detection

- **Experiment ID:** AWS-008
- **Objective:** To prove `.github/workflows/drift.yml` detects an out-of-band manual change on a live AWS resource (RDS security group tag) using read-only `/ci/gha-plan` and opens a redacted GitHub issue automatically.
- **Hypothesis:** Adding a manual tag `DriftTest=manual-console-change` to the RDS security group causes `terraform plan -detailed-exitcode` to exit `2`, print a redacted diff, and open an alert issue in GitHub.
- **Environment:** AWS `us-east-1`, live `aws/dev` stack (VPC, EKS, RDS `sg-07d412e0873bf3b36`), GitHub Actions `.github/workflows/drift.yml` (run `52608580542`) assuming `/ci/gha-plan` on `main`, date `2026-12-29`.
- **Test:**
  1. Added a manual tag via `aws ec2 create-tags --resources sg-07d412e0873bf3b36 --tags Key=DriftTest,Value=manual-console-change`.
  2. Triggered `.github/workflows/drift.yml` (`env=dev`, run `52608580542`).
  3. Inspected the auto-opened GitHub issue (`#88`) to confirm the tag drift was caught and all 12-digit AWS account IDs were redacted.
  4. Removed the test tag (`aws ec2 delete-tags`) and closed Issue #88.
- **Expected Result:** `drift.yml` exits non-zero on exit code `2` and creates Issue #88 showing `- "DriftTest" = "manual-console-change" -> null` on `module.postgres.aws_security_group.this`.
- **Actual Result (PASS):**
  - Run `52608580542` detected drift at `2026-12-29T20:36:40Z` and automatically created Issue #88 (`drift(aws/dev): Terraform drift detected`):
    ```text
    # module.postgres.aws_security_group.this will be updated in-place
    ~ resource "aws_security_group" "this" {
          id   = "sg-07d412e0873bf3b36"
          name = "miniflux-dev-postgres-sg"
        ~ tags = {
            - "DriftTest" = "manual-console-change" -> null
          }
      }
    ```
  - All 12-digit account IDs in the issue body were redacted as `<REDACTED>`.
  - Removed the `DriftTest` tag right after verification and closed Issue #88.
- **Analysis:** Drift detection caught the manual tag change in under 30 seconds using read-only `/ci/gha-plan`. It also surfaced a subtle real-world Terraform finding: the community EKS module's default KMS key admin policy uses `data.aws_caller_identity.current.arn`, so planning as `/ci/gha-plan` shows a diff against `/ci/gha-apply` on the KMS key policy.
- **Remediation:** In a follow-up hardening pass, set `kms_key_administrators` explicitly to `/ci/gha-apply` in `modules/aws-eks` so read-only plans never show caller-identity diff noise on the KMS key policy.
- **Retest:** 2026-12-29 (verified live in run `52608580542` and Issue #88).
