# SEC-014: AWS CloudTrail Active Logging and GuardDuty Account Check

- **Experiment ID:** SEC-014
- **Objective:** To enable AWS CloudTrail management-event logging, confirm active log delivery to S3, and check AWS GuardDuty availability on this AWS account.
- **Hypothesis:** CloudTrail management events enable at `$0` in `infrastructure/bootstrap/aws/` and deliver `.json.gz` logs to S3; GuardDuty enables if the account has an active GuardDuty subscription.
- **Environment:** AWS account `<AWS_ACCOUNT_ID>`, region `us-east-1`, date `2026-12-29`.
- **Test:**
  1. Applied `infrastructure/bootstrap/aws/cloudtrail.tf` creating multi-region trail `miniflux-management-trail` with SHA-256 log-file validation writing to private SSE-S3 bucket `miniflux-ep-cloudtrail-susu10-10` (30-day expiry, TLS-only + `aws:SourceArn` policy, management events only).
  2. Checked live trail status via `aws cloudtrail get-trail-status --name miniflux-management-trail --region us-east-1`.
  3. Checked live log delivery in S3 via `aws s3 ls s3://miniflux-ep-cloudtrail-susu10-10/AWSLogs/ --recursive`.
  4. Checked GuardDuty access via `aws guardduty list-detectors --region us-east-1`.
- **Expected Result:** CloudTrail reports `IsLogging: true` with delivered S3 objects, and GuardDuty detector access is confirmed.
- **Actual Result (CloudTrail PASS; GuardDuty not subscribed on account):**
  - CloudTrail live status (`aws cloudtrail get-trail-status`):
    ```json
    {
        "IsLogging": true,
        "LatestDeliveryAttemptSucceeded": "2026-12-29T20:57:38Z",
        "TimeLoggingStarted": "2026-12-29T18:52:13Z",
        "TimeLoggingStopped": ""
    }
    ```
  - Delivered S3 log files and SHA-256 digest files (`aws s3 ls s3://miniflux-ep-cloudtrail-susu10-10/AWSLogs/ --recursive`, redacted):
    ```text
    2026-12-29 22:52:39   28156 AWSLogs/<AWS_ACCOUNT_ID>/CloudTrail/us-east-1/2026/12/29/<AWS_ACCOUNT_ID>_CloudTrail_us-east-1_20261229T2055Z_30x6XPYJDW1pwLyr.json.gz
    2026-12-29 22:57:39   25618 AWSLogs/<AWS_ACCOUNT_ID>/CloudTrail/us-east-1/2026/12/29/<AWS_ACCOUNT_ID>_CloudTrail_us-east-1_20261229T2100Z_2HnEhMJkstvQAh0a.json.gz
    2026-12-29 21:54:09    2717 AWSLogs/<AWS_ACCOUNT_ID>/CloudTrail-Digest/us-east-1/2026/12/29/<AWS_ACCOUNT_ID>_CloudTrail-Digest_us-east-1_miniflux-management-trail_us-east-1_20261229T195213Z.json.gz
    2026-12-29 22:53:54    3129 AWSLogs/<AWS_ACCOUNT_ID>/CloudTrail-Digest/us-east-1/2026/12/29/<AWS_ACCOUNT_ID>_CloudTrail-Digest_us-east-1_miniflux-management-trail_us-east-1_20261229T205213Z.json.gz
    ```
  - GuardDuty API check returned:
    ```text
    aws: [ERROR]: An error occurred (SubscriptionRequiredException) when calling the ListDetectors operation: The AWS Access Key Id needs a subscription for the service
    ```
- **Analysis:** CloudTrail is actively logging management events and delivering both compressed event logs and hourly SHA-256 `CloudTrail-Digest` files to S3 at `$0`. GuardDuty returned `SubscriptionRequiredException`, showing GuardDuty is not subscribed on this account. We kept this account strictly within its existing free-plan boundaries rather than subscribing or risking plan changes, and documented the API response honestly.
- **Remediation:** Keep CloudTrail active in `bootstrap/aws` for IAM Access Analyzer tightening on 31 Dec; in a subscribed production account, enable `aws_guardduty_detector` with EKS audit log and RDS protection features.
- **Retest:** 2026-12-29 (CloudTrail `IsLogging: true` and S3 log delivery verified live; GuardDuty subscription status confirmed via AWS CLI).
