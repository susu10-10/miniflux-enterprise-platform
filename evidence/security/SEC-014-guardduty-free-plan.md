# SEC-014: AWS CloudTrail Active and GuardDuty Free Account Plan Check

- **Experiment ID:** SEC-014
- **Objective:** To enable AWS CloudTrail management-event logging and check AWS GuardDuty availability on this AWS account.
- **Hypothesis:** CloudTrail management events enable at `$0` in `infrastructure/bootstrap/aws/`, and GuardDuty enables unless restricted by the AWS Free Account Plan.
- **Environment:** AWS account `<AWS_ACCOUNT_ID>`, region `us-east-1`, AWS Free Account Plan, date `2026-12-29`.
- **Test:**
  1. Applied `infrastructure/bootstrap/aws/cloudtrail.tf` creating multi-region trail `miniflux-management-trail` with SHA-256 log-file validation writing to private SSE-S3 bucket `miniflux-ep-cloudtrail-susu10-10` (30-day expiry, TLS-only + `aws:SourceArn` policy, management events only).
  2. Ran `aws guardduty list-detectors --region us-east-1` to verify GuardDuty service access on the account.
- **Expected Result:** CloudTrail is active and logging management events; GuardDuty detector access is verified.
- **Actual Result (CloudTrail PASS; GuardDuty blocked by AWS Free Account Plan):**
  - CloudTrail applied cleanly in `infrastructure/bootstrap/aws/` (PR #77):
    ```text
    cloudtrail_arn = "arn:aws:cloudtrail:us-east-1:<AWS_ACCOUNT_ID>:trail/miniflux-management-trail"
    cloudtrail_bucket_name = "miniflux-ep-cloudtrail-susu10-10"
    cloudtrail_name = "miniflux-management-trail"
    ```
  - GuardDuty API check returned:
    ```text
    aws: [ERROR]: An error occurred (SubscriptionRequiredException) when calling the ListDetectors operation: The AWS Access Key Id needs a subscription for the service
    ```
- **Analysis:** Just like AWS Organizations, Control Tower, `t3.medium`, and 7-day RDS backup retention, Amazon GuardDuty is not included in the AWS Free Account Plan and requires upgrading to a paid AWS plan. Rather than upgrading off the Free Plan or faking a finding screenshot, we kept CloudTrail management events active at `$0` (feeding the 31 Dec IAM Access Analyzer policy tightening) and documented the exact GuardDuty restriction honestly.
- **Remediation:** Keep CloudTrail active in `bootstrap/aws`; in a paid production account, enable `aws_guardduty_detector` and `aws_guardduty_detector_feature` for EKS audit logs and RDS protection.
- **Retest:** 2026-12-29 (CloudTrail active; GuardDuty restriction confirmed via AWS CLI).
