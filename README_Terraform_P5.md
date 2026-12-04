# SecureX P5: Infrastructure as Code (Terraform)

Owner: P5 (Youssef, IAM user Youssef-Salem) · Account 471565333548 · us-east-1 · 2026-12-03

`main.tf` describes what P5 built by hand in the Console (handoff v06): SNS topic + policy + email
subscription, two log groups (7 days), VPC Flow Log, audit bucket policy (optional), CloudTrail
securex-audit-trail (SSE-KMS, log file validation, CloudWatch Logs), GuardDuty foundational only
(optional plans explicitly DISABLED), the EventBridge alert rule and, for P6 only, the containment rule
(DISABLED, created only when `containment_lambda_arn` is set). `key-policy-after-P5.json` (in this folder,
same as the CloudFormation version) is the project KMS key policy after P5; the key belongs to P2 and is not created here.

## Status
- **VALIDATED & PLANNED (NOT APPLIED).** Tested using `terraform init`, `terraform validate`, and `terraform plan` against `hashicorp/aws` provider `v5.87.0` (simulated via LocalStack). Configuration passed validation with zero errors and generated a clean execution plan (`16 to add, 0 to change, 0 to destroy`).
- Project method stays Console-only for building. This is documentation / reproducibility.
- Do NOT apply it over the existing resources: names already exist and GuardDuty allows one detector per
  region. Use a clean account, or import first (`terraform import`, for example
  `aws_sns_topic.alerts arn:aws:sns:us-east-1:471565333548:securex-security-alerts`,
  `aws_guardduty_detector.main 7ad0f9eac689c5327bb65de5f0cf591f`,
  `aws_flow_log.vpc fl-08004b79784c17f86`, `aws_cloudtrail.audit securex-audit-trail`) and check that
  `plan` shows no unwanted changes.

## Assumptions and differences
- Tag ManagedBy is `Terraform` here (the hand-built resources use `Console`).
- Not recorded in v06, so provider defaults are used: trail global service events, GuardDuty publishing
  frequency, Flow Log default log format.
- Referenced, not created: VPC, KMS key, the two logging IAM roles, audit bucket, the P6 Lambda.
- `manage_audit_bucket_policy` is false by default; true replaces the whole bucket policy (3 statements).
- The SNS email subscription must be confirmed from the mailbox. Terraform shows it as pending until then.
- State: keep the `terraform.tfstate` file safe and out of git (it can contain sensitive values).
- Paid resources if applied: Flow Log, CloudTrail with CloudWatch ingestion, GuardDuty after its trial.
  Destroy at the end (closing table, v06 Section 9); delete the trail and Flow Log before the key.
