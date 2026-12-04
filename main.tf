# SecureX Stage P5 (Detection, Logging and Alerts) as Terraform.
# Documents what P5 built by hand in the Console (handoff v06).
# STATUS: written but NOT RUN (terraform init/validate/plan/apply were never executed).
# The resources already exist: use a clean account, or import them (see README).

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      Project     = "SecureX"
      Environment = "Project"
      Owner       = "P5"
      ManagedBy   = "Terraform"
    }
  }
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# ---------------- Variables ----------------
variable "notification_email" {
  type        = string
  description = "Team shared email for SNS alerts (not stored in the handoff)"
}

variable "vpc_id" {
  type    = string
  default = "vpc-07c8cce40b4f09fcc"
}

variable "audit_bucket_name" {
  type    = string
  default = "securex-audit-471565333548-top1team"
}

variable "kms_key_arn" {
  type    = string
  default = "arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9"
}

variable "flowlogs_role_arn" {
  type    = string
  default = "arn:aws:iam::471565333548:role/securex-vpc-flowlogs-role"
}

variable "cloudtrail_role_arn" {
  type    = string
  default = "arn:aws:iam::471565333548:role/securex-audit-cloudtrail-role"
}

variable "manage_audit_bucket_policy" {
  type        = bool
  default     = false
  description = "true replaces the whole audit bucket policy (3 statements). Keep false if it is managed elsewhere (P3) or by hand."
}

variable "containment_lambda_arn" {
  type        = string
  default     = ""
  description = "P6 only. Leave empty until the Lambda securex-ir-containment exists."
}

locals {
  account_id = data.aws_caller_identity.current.account_id
  trail_name = "securex-audit-trail"
  trail_arn  = "arn:aws:cloudtrail:${data.aws_region.current.name}:${local.account_id}:trail/${local.trail_name}"
}

# ---------------- A: SNS ----------------
resource "aws_sns_topic" "alerts" {
  name = "securex-security-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.notification_email # must be confirmed from the mailbox
}

resource "aws_sns_topic_policy" "alerts" {
  arn = aws_sns_topic.alerts.arn
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "__default_statement_ID"
        Effect    = "Allow"
        Principal = { AWS = "*" }
        Action = [
          "SNS:Publish",
          "SNS:RemovePermission",
          "SNS:SetTopicAttributes",
          "SNS:DeleteTopic",
          "SNS:ListSubscriptionsByTopic",
          "SNS:GetTopicAttributes",
          "SNS:AddPermission",
          "SNS:Subscribe",
        ]
        Resource  = aws_sns_topic.alerts.arn
        Condition = { StringEquals = { "AWS:SourceAccount" = local.account_id } }
      },
      {
        # No Condition on purpose: EventBridge topic policies cannot use Condition blocks.
        Sid       = "AllowEventBridgePublish"
        Effect    = "Allow"
        Principal = { Service = "events.amazonaws.com" }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.alerts.arn
      },
    ]
  })
}

# ---------------- A: Log groups (retention 7 days) ----------------
resource "aws_cloudwatch_log_group" "flowlogs" {
  name              = "/aws/securex/vpc-flowlogs"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "cloudtrail" {
  name              = "/aws/securex/cloudtrail"
  retention_in_days = 7
}

# ---------------- B: VPC Flow Logs ----------------
resource "aws_flow_log" "vpc" {
  vpc_id                   = var.vpc_id
  traffic_type             = "ALL"
  log_destination_type     = "cloud-watch-logs"
  log_destination          = aws_cloudwatch_log_group.flowlogs.arn
  iam_role_arn             = var.flowlogs_role_arn
  max_aggregation_interval = 600

  tags = {
    Name = "securex-vpc-flowlog"
  }
}

# ---------------- C: Audit bucket policy + CloudTrail ----------------
resource "aws_s3_bucket_policy" "audit" {
  count  = var.manage_audit_bucket_policy ? 1 : 0
  bucket = var.audit_bucket_name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          "arn:aws:s3:::${var.audit_bucket_name}",
          "arn:aws:s3:::${var.audit_bucket_name}/*",
        ]
        Condition = { Bool = { "aws:SecureTransport" = "false" } }
      },
      {
        Sid       = "AWSCloudTrailAclCheck"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:GetBucketAcl"
        Resource  = "arn:aws:s3:::${var.audit_bucket_name}"
        Condition = { StringEquals = { "aws:SourceArn" = local.trail_arn } }
      },
      {
        Sid       = "AWSCloudTrailWrite"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "arn:aws:s3:::${var.audit_bucket_name}/AWSLogs/${local.account_id}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl"  = "bucket-owner-full-control"
            "aws:SourceArn" = local.trail_arn
          }
        }
      },
    ]
  })
}

resource "aws_cloudtrail" "audit" {
  name                          = local.trail_name
  s3_bucket_name                = var.audit_bucket_name
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  enable_logging                = true
  kms_key_id                    = var.kms_key_arn
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.cloudtrail.arn}:*"
  cloud_watch_logs_role_arn     = var.cloudtrail_role_arn

  # Management events only. No S3 data events, no Insights.
  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  # CloudTrail checks the bucket policy at creation: it must exist first.
  depends_on = [aws_s3_bucket_policy.audit]
}

# ---------------- D: GuardDuty (foundational only) ----------------
resource "aws_guardduty_detector" "main" {
  enable = true
}

# Optional plans explicitly OFF (cost control).
resource "aws_guardduty_detector_feature" "off" {
  for_each = toset([
    "S3_DATA_EVENTS",
    "EKS_AUDIT_LOGS",
    "EBS_MALWARE_PROTECTION",
    "RDS_LOGIN_EVENTS",
    "LAMBDA_NETWORK_LOGS",
    "RUNTIME_MONITORING",
  ])
  detector_id = aws_guardduty_detector.main.id
  name        = each.key
  status      = "DISABLED"
}

# ---------------- E: EventBridge ----------------
resource "aws_cloudwatch_event_rule" "alert" {
  name  = "securex-guardduty-alert-rule"
  state = "ENABLED"
  event_pattern = jsonencode({
    source        = ["aws.guardduty"]
    "detail-type" = ["GuardDuty Finding"]
    detail = {
      severity = [{ numeric = [">=", 7] }]
    }
  })
}

resource "aws_cloudwatch_event_target" "alert_to_sns" {
  rule      = aws_cloudwatch_event_rule.alert.name
  target_id = "securex-alerts-topic"
  arn       = aws_sns_topic.alerts.arn
}

# P6 rule: created only when a Lambda ARN is given; always DISABLED until the team approves.
resource "aws_cloudwatch_event_rule" "containment" {
  count = var.containment_lambda_arn != "" ? 1 : 0
  name  = "securex-guardduty-containment-rule"
  state = "DISABLED"
  event_pattern = jsonencode({
    source        = ["aws.guardduty"]
    "detail-type" = ["GuardDuty Finding"]
    detail = {
      resource = { resourceType = ["Instance"] }
      severity = [{ numeric = [">=", 7] }]
    }
  })
}

resource "aws_cloudwatch_event_target" "containment" {
  count     = var.containment_lambda_arn != "" ? 1 : 0
  rule      = aws_cloudwatch_event_rule.containment[0].name
  target_id = "securex-ir-containment"
  arn       = var.containment_lambda_arn
}

resource "aws_lambda_permission" "containment" {
  count         = var.containment_lambda_arn != "" ? 1 : 0
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = var.containment_lambda_arn
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.containment[0].arn
}

# ---------------- Outputs ----------------
output "topic_arn" { value = aws_sns_topic.alerts.arn }
output "trail_arn" { value = aws_cloudtrail.audit.arn }
output "detector_id" { value = aws_guardduty_detector.main.id }
output "flow_log_id" { value = aws_flow_log.vpc.id }
output "alert_rule_arn" { value = aws_cloudwatch_event_rule.alert.arn }
