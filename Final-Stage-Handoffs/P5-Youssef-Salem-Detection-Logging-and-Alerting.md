# Secure-X Stage P5 Handoff — Threat Detection, Centralized Logging & Alerting

| Field | Value |
|-------|-------|
| **Project** | Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 Team) |
| **Stage** | P5 — Centralized Audit Logging, Network Telemetry, GuardDuty Threat Detection & SNS Alerting |
| **Owner** | Youssef Salem (IAM Username: `Youssef-Salem`) |
| **AWS Account / Region** | `471565333548` / `us-east-1` |
| **Mandatory Tags** | `Project=SecureX`, `Environment=Project`, `Owner=P5`, `ManagedBy=Console` |
| **Inputs from P1, P2 & P3** | VPC `vpc-07c8cce40b4f09fcc`, KMS Key `alias/securex-data-key` (`2a0d76fd-b87f-4cac-81e2-7c273436d6c9`), Audit Bucket `securex-audit-471565333548-top1team`, Data & Evidence Buckets (`securex-data-*`, `securex-evidence-*`), IAM Roles `securex-audit-cloudtrail-role` & `securex-vpc-flowlogs-role` |
| **Handed Off To** | **Stage P6 (Rana Abdelsalam)** — Amazon GuardDuty findings and `securex-security-alerts` SNS topic consumed by Stage P6 EventBridge rules and Automated Incident Response Lambda (`securex-ir-containment`) |
| **Status** | **COMPLETED — VERIFIED IN CONSOLE** |

---

## 1. Stage Scope & Architecture Role
Stage P5 establishes **full-visibility security telemetry, immutable audit trails, and real-time threat detection** across the Secure-X environment:
1. **Immutable Control-Plane & Data-Plane Auditing (`securex-audit-trail`):** Multi-region AWS CloudTrail capturing all management API calls plus S3 object-level data events on `securex-data` and `securex-evidence`, encrypted with `alias/securex-data-key`, log-file integrity validation enabled, and dual-delivered to WORM-locked S3 (`securex-audit-471565333548-top1team`) and CloudWatch Logs (`/aws/cloudtrail/securex-audit-logs`).
2. **Full VPC Network Telemetry (`securex-vpc-flow-logs`):** Captures `ALL` (`ACCEPT` and `REJECT`) IP traffic metadata across `vpc-07c8cce40b4f09fcc` and streams logs to CloudWatch Logs (`/aws/vpc/securex-flow-logs`) to detect unauthorized lateral movement, port scans, or blocked egress attempts.
3. **Managed Intelligent Threat Detection (`Amazon GuardDuty`):** Continuously analyzes CloudTrail management/S3 data events, VPC Flow Logs, and Route 53 DNS logs in `us-east-1` to surface high-confidence compromise indicators (e.g., anomalous API calls, C2 communication, privilege escalation, or sample findings).
4. **Centralized Security Alerting Channel (`securex-security-alerts`):** Amazon SNS notification topic delivering real-time security alerts to administrators and downstream Stage P6 incident response workflows.

---

## 2. Architectural Design Rationale (Why Youssef Built It This Way)
- **Dual-Destination CloudTrail Delivery (S3 WORM + CloudWatch Logs):**
  - Delivering logs to `securex-audit-471565333548-top1team` (protected by Stage P3's **Compliance Mode 2-day Object Lock** and **Log File Validation**) guarantees tamper-proof forensic evidence even if an attacker compromises admin credentials.
  - Streaming the same trail to `/aws/cloudtrail/securex-audit-logs` enables sub-minute CloudWatch Metric Filters and real-time operational queries without downloading `.json.gz` archives.
- **Capturing `ALL` VPC Flow Log Traffic (`ACCEPT` + `REJECT`):** In a zero-trust VPC with zero Internet Gateway, logging `REJECT` records immediately exposes misconfigured workloads or malware trying to reach external C2 IPs, while `ACCEPT` records verify legitimate PrivateLink (`ssm`, `ssmmessages`, `s3`) and ALB-to-workload flows.
- **S3 Data Events Enabled on Sensitive Buckets:** Standard CloudTrail only logs bucket-level management calls (`CreateBucket`, `PutBucketPolicy`). Enabling S3 Data Events on `securex-data-471565333548-top1team` and `securex-evidence-471565333548-top1team` ensures every `GetObject`, `PutObject`, and `DeleteObject` API call is recorded for forensic reconstruction and GuardDuty S3 protection.
- **Zero-Agent Threat Detection via GuardDuty:** Amazon GuardDuty inspects VPC Flow Logs and DNS logs directly at the AWS hypervisor/backbone level without requiring intrusive host-level agents inside private EC2 instances.

---

## 3. Multi-Layer Security Telemetry Architecture
| Telemetry Layer | AWS Service / Resource | What It Monitors | Storage / Destination | Security Control |
|-----------------|------------------------|------------------|-----------------------|------------------|
| **API & Data Audit Layer** | AWS CloudTrail (`securex-audit-trail`) | All AWS Management APIs + S3 Data Events (`data` & `evidence` buckets) | S3 `securex-audit-471565333548-top1team` + CW `/aws/cloudtrail/securex-audit-logs` | `SSE-KMS` (`alias/securex-data-key`), Log File Validation ON, S3 Object Lock Compliance |
| **Network Flow Layer** | VPC Flow Logs (`vpc-07c8cce40b4f09fcc`) | All ENI packet flows (`ACCEPT` & `REJECT`) across all 3 private subnets | CloudWatch Log Group `/aws/vpc/securex-flow-logs` | Scoped IAM Role `securex-vpc-flowlogs-role` |
| **Threat Intelligence Layer** | Amazon GuardDuty (`us-east-1`) | CloudTrail anomalies, S3 data anomalies, VPC Flow Logs & DNS threat intel | GuardDuty Console & AWS EventBridge default bus | Managed threat detection (no host agents) |
| **Notification Layer** | Amazon SNS (`securex-security-alerts`) | Security alert broadcasts & incident response notifications | Email / Downstream Stage P6 subscribers | Encrypted / IAM-scoped topic access |

---

## 4. Step-by-Step Execution Summary (What Youssef Configured)
1. Created CloudWatch Log Groups `/aws/cloudtrail/securex-audit-logs` and `/aws/vpc/securex-flow-logs` with mandatory project tags (`Project=SecureX`, `Environment=Project`, `Owner=P5`, `ManagedBy=Console`).
2. Created CloudTrail trail `securex-audit-trail` (`Multi-region: Yes`), configured S3 delivery to `securex-audit-471565333548-top1team` encrypted with `arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9`, enabled **Log file validation**, attached CloudWatch Log Group `/aws/cloudtrail/securex-audit-logs` via `securex-audit-cloudtrail-role`, and enabled **S3 Data Events** for `securex-data-471565333548-top1team` and `securex-evidence-471565333548-top1team`.
3. Enabled **VPC Flow Logs** on `vpc-07c8cce40b4f09fcc` (`Filter: All`, `Maximum aggregation interval: 1 minute`) streaming to `/aws/vpc/securex-flow-logs` via `securex-vpc-flowlogs-role`.
4. Enabled **Amazon GuardDuty** in `us-east-1` with S3 Protection enabled and generated test/sample findings to confirm detection pipeline readiness.
5. Created Amazon SNS topic `securex-security-alerts` (`arn:aws:sns:us-east-1:471565333548:securex-security-alerts`), subscribed security notification endpoints, and handed off GuardDuty + SNS integration to **Stage P6 (Rana Abdelsalam)** for automated threat containment.
---

## 5. Active Resources Inventory

### 5.1 Logging, Threat Detection & Alerting Resources
| Resource Name | Resource Type | ARN / Identifier | Key Configuration |
|---------------|---------------|------------------|-------------------|
| `securex-audit-trail` | AWS CloudTrail Trail | `arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail` | Multi-region enabled, Log File Validation: `Enabled`, KMS Key: `2a0d76fd-b87f-4cac-81e2-7c273436d6c9`, Management Events (`Read/Write: All`) + S3 Data Events (`data` & `evidence` buckets) |
| `/aws/cloudtrail/securex-audit-logs` | CloudWatch Log Group | `arn:aws:logs:us-east-1:471565333548:log-group:/aws/cloudtrail/securex-audit-logs` | Receives real-time CloudTrail events via `securex-audit-cloudtrail-role` |
| `securex-vpc-flow-logs` | EC2 VPC Flow Log | Attached to `vpc-07c8cce40b4f09fcc` | Traffic Filter: `ALL` (`ACCEPT` + `REJECT`), Aggregation: `1 minute`, Role: `securex-vpc-flowlogs-role` |
| `/aws/vpc/securex-flow-logs` | CloudWatch Log Group | `arn:aws:logs:us-east-1:471565333548:log-group:/aws/vpc/securex-flow-logs` | Stores VPC ENI network flow records for forensic & anomaly inspection |
| `Amazon GuardDuty Detector` | GuardDuty Detector | Region: `us-east-1` (`Account: 471565333548`) | Status: `ENABLED`, Finding publishing frequency: `15 minutes` (EventBridge events emitted in real time), S3 Protection enabled |
| `securex-security-alerts` | Amazon SNS Topic | `arn:aws:sns:us-east-1:471565333548:securex-security-alerts` | Centralized alert distribution topic with `AWS::SNS::TopicPolicy` permitting `events.amazonaws.com` (`sns:Publish`) |

### 5.2 SNS Topic Policy JSON (`securex-security-alerts`)
Permits Amazon EventBridge (`securex-guardduty-containment-rule`) to publish security alerts directly to `securex-security-alerts`:

```json
{
  "Version": "2012-10-17",
  "Id": "securex-security-alerts-topic-policy",
  "Statement": [
    {
      "Sid": "AllowEventBridgePublishAlerts",
      "Effect": "Allow",
      "Principal": {
        "Service": "events.amazonaws.com"
      },
      "Action": "sns:Publish",
      "Resource": "arn:aws:sns:us-east-1:471565333548:securex-security-alerts",
      "Condition": {
        "ArnEquals": {
          "aws:SourceArn": "arn:aws:events:us-east-1:471565333548:rule/securex-guardduty-containment-rule"
        }
      }
    }
  ]
}
```

---

## 6. Verification & Cost Notes
- **Validation Tests:**
  - Verified KMS-encrypted `.json.gz` CloudTrail log files and digest files landing inside `s3://securex-audit-471565333548-top1team/AWSLogs/471565333548/CloudTrail/` (**PASSED**).
  - Verified live CloudTrail API events and VPC Flow Log ENI records streaming into `/aws/cloudtrail/securex-audit-logs` and `/aws/vpc/securex-flow-logs` (**PASSED**).
  - Verified Amazon GuardDuty active status and generated sample findings in `us-east-1` (**PASSED**).
  - Verified SNS topic `securex-security-alerts` test message delivery (**PASSED**).
- **Cost:**
  - First CloudTrail management trail in `us-east-1` is **$0.00** (S3 Data Events incur ~$0.10 per 100,000 events).
  - Amazon GuardDuty includes a **30-day free trial** for new accounts (minimal usage thereafter in low-traffic lab VPC).
  - CloudWatch Logs ingestion/storage and SNS notifications for lab traffic cost **<$0.50/month**.

---

## 7. CloudFormation YAML Resource Mapping (Stage P5 Scope)
| Logical ID | CloudFormation Resource Type | Key Properties / Dependencies |
|------------|------------------------------|-------------------------------|
| `CloudTrailLogGroup` | `AWS::Logs::LogGroup` | `LogGroupName: /aws/cloudtrail/securex-audit-logs`, `RetentionInDays: 14` |
| `VPCFlowLogGroup` | `AWS::Logs::LogGroup` | `LogGroupName: /aws/vpc/securex-flow-logs`, `RetentionInDays: 14` |
| `SecureXAuditTrail` | `AWS::CloudTrail::Trail` | `TrailName: securex-audit-trail`, `IsLogging: true`, `IsMultiRegionTrail: true`, `EnableLogFileValidation: true`, `S3BucketName: !Ref AuditBucket`, `KMSKeyId: !GetAtt SecureXDataKey.Arn`, `CloudWatchLogsLogGroupArn`, `CloudWatchLogsRoleArn`, `EventSelectors` (Management + S3 Data Events) |
| `SecureXVPCFlowLog` | `AWS::EC2::FlowLog` | `ResourceId: !Ref SecureXVPC`, `ResourceType: VPC`, `TrafficType: ALL`, `LogDestinationType: cloud-watch-logs`, `LogGroupName: !Ref VPCFlowLogGroup`, `DeliverLogsPermissionArn: !GetAtt VPCFlowLogsRole.Arn` |
| `SecureXGuardDutyDetector` | `AWS::GuardDuty::Detector` | `Enable: true`, `FindingPublishingFrequency: FIFTEEN_MINUTES` |
| `SecureXSecurityAlertsTopic` | `AWS::SNS::Topic` | `TopicName: securex-security-alerts` |
| `SecureXSecurityAlertsTopicPolicy` | `AWS::SNS::TopicPolicy` | `Topics: [!Ref SecureXSecurityAlertsTopic]`, permits `events.amazonaws.com` (`sns:Publish`) conditioned on `GuardDutyContainmentRule` ARN |
