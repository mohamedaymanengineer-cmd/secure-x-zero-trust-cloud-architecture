# **SecureX Consolidated Handoff: P1 + P2 + P3 + P4 + P5 (v06)** 

Latest stage: P5 (Detection, logging and alerts) · Owner: Youssef (IAM user: Youssef-Salem) · Date: 2026-11-21 · Builds on P1 v02, P2 v03.1, P3 v04 and P4 v05 (all kept as earlier records; their content is carried forward below) · Status: READY FOR NEXT STAGE (P6), with documented deferred work (Section 8). By team decision (USER-CONFIRMED) the P6 owner accepts it, nobody waits for anyone, and whoever needs something does it and records it. Earlier records contain open acceptance fields: ignore them. Everything done in Stage P5 was done by P5. 

|**Field**|**Value**|
|---|---|
|Project|Secure-X Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 team), lab / proof of concept|
|AWS account / region|471565333548 / us-east-1|
|Prefix / suffix|securex / top1team (digit 1)|
|Tags on everything|Project=SecureX, Environment=Project, Owner=P1..P6, ManagedBy=Console|
|Budget|USD 50 max, about 40 days. The earlier figure "about 48.50 USD left at the end of P2" is an estimate and is NOT verified. P4 and P5 added costs (Section 9). The real remaining budget is UNKNOWN: P5 could not open Billing ("You need permissions", Section 9).|
|Status labels|Times are UTC unless marked EET (UTC+2). Labels: CONFIRMED (seen in Console), USER-CONFIRMED (stated by owner), PLANNED, DEFERRED, UNKNOWN, FAILED, NOT RUN. Test results: PASSED / FAILED / NOT RUN.|

## **0. Project overview and stage status** 

Goal: show that a private EC2 instance can be protected in layers and automatically isolated when a serious finding appears. Design: one EC2 instance (securex-app-01) in a private subnet with no internet, reaching S3 only through an S3 gateway endpoint under a least-privilege role; data in KMS-encrypted S3 buckets with Object Lock; Macie for sensitive-data discovery; CloudTrail, VPC Flow Logs and GuardDuty for visibility; EventBridge sends high-severity instance findings to a Lambda that replaces the instance security groups with an empty quarantine group, adds an emergency deny policy to the instance role, removes the instance profile and alerts through SNS. Nothing is restored automatically; recovery is a human review. 

|**Stage**|**Scope**|**Status**|
|---|---|---|
|P1|VPC, 2 private subnets, route tables, 3 security groups, S3 gateway endpoint (Mohamed Ayman)|DONE, verified|
|P2|KMS key, 4 service roles, IAM policies (Ahmed Ehab). Closed: later owners edit P2 resources themselves and record it|DONE, verified|
|P3|3 S3 buckets, Object Lock, bucket policies, Macie (Donia Elmasry)|DONE, verified|
|P4|EC2 instance securex-app-01, temporary SSM endpoints, workload connectivity tests (Ghada AboElfadl)|DONE, verified|
|P5|SNS, log groups, Flow Logs, CloudTrail, GuardDuty, EventBridge alert rule (Youssef)|DONE (this record). Containment rule NOT created: handed to P6 as exact JSON (Section 7.8)|
|P6|Lambda containment, safe tests, final validation and cleanup plan|NEXT|

P6 will: create the Lambda and its log group, the test bus and rule, create the real GuardDuty containment rule (disabled until the Lambda exists), narrow the containment policy, test with DRY_RUN first, and prepare the final cleanup plan. P5 did no real containment. 

## **1. Buckets (P3)** 

|**Bucket**|**Object Lock**|**Bucket Key**|
|---|---|---|
|securex-data-471565333548-top1team<br>(arn:aws:s3:::securex-data-471565333548-top1team)|Governance, default retention 1 day|Enabled|
|securex-evidence-471565333548-top1team<br>(arn:aws:s3:::securex-evidence-471565333548-top1team)|Governance, default retention 1 day|Enabled|
|securex-audit-471565333548-top1team<br>(arn:aws:s3:::securex-audit-471565333548-top1team)|Disabled (by design)|Disabled (CONFIRMED on a delivered CloudTrail object in P5)|

All 3 buckets: Block Public Access on (all 4), Bucket owner enforced, versioning enabled, default encryption SSE-KMS with alias/securex-data-key (arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9), four project tags. No Compliance mode, no Legal hold. Evidence is empty. The audit bucket now holds CloudTrail log files (Section 4). Bucket Key stays off on the audit bucket so the CloudTrail encryption-context condition in the key policy is not affected. 

## **2. Bucket policies** 

Data and evidence buckets (CONFIRMED, P3): each has only this statement, with its own bucket name in Resource. No SourceVpce deny, no public statement. 

```
{
 "Version": "2012-10-17",
 "Statement": [
  {
   "Sid": "DenyInsecureTransport",
   "Effect": "Deny",
   "Principal": "*",
   "Action": "s3:*",
   "Resource": [
    "arn:aws:s3:::<BUCKET-NAME>",
    "arn:aws:s3:::<BUCKET-NAME>/*"
   ],
   "Condition": { "Bool": { "aws:SecureTransport": "false" } }
  }
 ]
}
```

Audit bucket securex-audit-471565333548-top1team: CHANGED BY P5 (saved successfully, 3 statements CONFIRMED by P5 screenshots). DenyInsecureTransport was kept; the two CloudTrail delivery statements were added. 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyInsecureTransport",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:*",
      "Resource": [
        "arn:aws:s3:::securex-audit-471565333548-top1team",
        "arn:aws:s3:::securex-audit-471565333548-top1team/*"
      ],
      "Condition": { "Bool": { "aws:SecureTransport": "false" } }
    },
    {
      "Sid": "AWSCloudTrailAclCheck",
      "Effect": "Allow",
      "Principal": { "Service": "cloudtrail.amazonaws.com" },
      "Action": "s3:GetBucketAcl",
      "Resource": "arn:aws:s3:::securex-audit-471565333548-top1team",
      "Condition": {
        "StringEquals": {
          "aws:SourceArn": "arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail"
        }
      }
    },
    {
      "Sid": "AWSCloudTrailWrite",
      "Effect": "Allow",
      "Principal": { "Service": "cloudtrail.amazonaws.com" },
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::securex-audit-471565333548-top1team/AWSLogs/471565333548/*",
      "Condition": {
        "StringEquals": {
          "s3:x-amz-acl": "bucket-owner-full-control",
          "aws:SourceArn": "arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail"
        }
      }
    }
  ]
}
```

Note for cleanup: the delivery statements name the trail securex-audit-trail. A trail with another name needs the statements updated. 

## **3. Objects and Object Lock** 

|**Key**|**Purpose**|
|---|---|
|demo/securex-test.txt (89 B, synthetic)|Workload test object (P3). Read successfully by P4.|
|demo/ (empty 0 B folder placeholder object)|Created from the Console on 2026-11-12.|
|demo/p4-write-test.txt (32 B, synthetic)|Written by P4 with the workload role on 2026-11-16 15:14:38 UTC, VersionId eB8wIHStxfIZjsR3FdsKiijUr977LbAF, SSE-KMS with the project key. Governance lock ended about 2026-11-17 15:14 UTC. For cleanup (still open, Section 8).|
|sample-data/securex-sample-records.txt (443 B, synthetic)|Macie discovery. The marker SECUREX-DEMO-ID-100001 is in 3 of 4 records.|
|delete-test/lock-test.txt (68 B)|Delete tests. A delete marker sits on top of it.|
|Audit bucket: AWSLogs/471565333548/CloudTrail/... (P5)|CloudTrail log files and digest files written by the trail. P5 checked one object: SSE-KMS with the project key, Bucket Key Disabled. Cleanup of the audit bucket: empty all versions (no Object Lock there).|

Every new object in the data and evidence buckets is locked in Governance mode for 1 day, including objects written by the workload role. The workload role cannot delete them and must never get s3:BypassGovernanceRetention. Cleanup of locked versions: wait 1 day, or use an administrator with s3:BypassGovernanceRetention. 

## **4. Tests** 

P3 tests (storage and Macie): 

|**Test**|**Expected**|**Actual**|**Result**|
|---|---|---|---|
|Privacy|BPA on for all 3; anonymous access denied|BPA On on all 3; raw object URL returned AccessDenied; Macie: 0 public buckets|PASSED|
|Encryption|SSE-KMS with the project key|3 objects show SSE-KMS with the project key; Macie shows SSE-KMS on 3 of 3 buckets|PASSED|
|Protected version deletion|Delete of a version inside retention refused (unless admin bypass)|Admin deletion succeeded with s3:BypassGovernanceRetention. Refusal for a user without bypass was not tested|NOT RUN (Section 8)|
|Delete marker vs version delete|Delete without version ID creates a marker; earlier version stays|delete-test/lock-test.txt: marker above the original version|PASSED|
|Macie discovery|Job completes; custom identifier detected|Job 2415799d46cff66491510ed8b1f1e249 Complete; finding with 3 matches|PASSED|

P4 tests (workload, executed with the AWS CLI of Amazon Linux 2023 inside Session Manager using the instance role, no access keys; USER-CONFIRMED decision): 

|**Test**|**Expected**|**Actual**|**Result**|
|---|---|---|---|
|No public exposure|No public IPv4/EIP; app route table has no 0.0.0.0/0|Public IPv4 empty; no default route in securex-app-rt|PASSED|
|Session Manager|Browser session opens without internet|Session opened (instance registered via the two interface endpoints)|PASSED|
|IMDSv2|Role name with token; 401 without|securex-ec2-lab-role; 401. Console shows V2 only|PASSED|
|Read demo/securex-test.txt|Content returned|Synthetic content returned|PASSED|
|List demo/|Objects listed|securex-test.txt and the 0 B placeholder listed|PASSED|
|Write demo/|Upload succeeds|demo/p4-write-test.txt uploaded|PASSED|
|SSE-KMS on written object|aws:kms with project key|aws:kms, key 2a0d76fd-..., BucketKeyEnabled true|PASSED|
|List outside demo/ (sample-data/)|AccessDenied|AccessDenied: s3:ListBucket, no identity-based policy allows it|PASSED|
|Negative external connectivity|Request to a public address fails|curl https://example.com (8 s): timed out, code 000|PASSED|
|EBS encryption with project key|Encrypted|Confirmed in the Console|PASSED|
|sts get-caller-identity|(not a required test)|Connect timeout: no STS endpoint|NOT APPLICABLE BY DESIGN|
|describe-iam-instance-profile-associations from the instance|(not a required test)|Connect timeout: no EC2 endpoint, and the workload role has no such permission. Permissions not broadened|NOT APPLICABLE|

P5 tests (executed by P5 in the Console; evidence = screenshots held by P5, not attached to this file; the email address and any accessKeyId in them must be masked before sharing): 

|**Test**|**Expected**|**Actual**|**Result**|
|---|---|---|---|
|SNS email subscription|Subscription Confirmed|Subscription edb438fd-03f2-4036-ab68-f5033b1eaa9b status Confirmed (Email)|PASSED|
|SNS test delivery|Test message arrives by email|Message "SecureX test" ("P5 test message, no secrets") received at 11:45 PM EET on 2026-11-18|PASSED|
|Log groups|Both exist with retention 7 days|/aws/securex/vpc-flowlogs and /aws/securex/cloudtrail exist, Standard class, retention 1 week (7 days), project tags (USER-CONFIRMED)|PASSED|
|VPC Flow Logs|Status Active; records arrive in /aws/securex/vpc-flowlogs|fl-08004b79784c17f86 Active. Streams eni-0e7449fa0a0e5fea1-all and eni-02c81ab027157cc6a-all held only NODATA records (no workload traffic while the instance was stopped; those ENIs are not the workload ENI and their owner was not identified). After the instance restart, stream eni-065813b17cc729f31-all showed an ACCEPT OK record at 2026-11-20T00:28:57Z: 10.60.10.59 to 52.217.224.106, port 443, protocol 6 (TCP), 23 packets, 2805 bytes. The destination was NOT identified (presumed S3, not verified)|PASSED|
|CloudTrail delivery|Log files arrive in the audit bucket encrypted with the project key; log file validation enabled|Log file validation Enabled; last log file delivered 2026-11-19 13:06:00 EET; checked object CloudTrail/us-east-1/2026/11/19/..._20261119T0930Z_... shows SSE-KMS with the project key, Bucket Key Disabled|PASSED|
|CloudTrail to CloudWatch|Events arrive in /aws/securex/cloudtrail|Stream 471565333548_CloudTrail_us-east-1_2 shows events (GetBucketAcl, GenerateDataKey, IAM user events)|PASSED|
|GuardDuty|Detector enabled; optional plans reviewed and recorded|Detector 7ad0f9eac689c5327bb65de5f0cf591f enabled; foundational Enabled; all optional plans Not enabled (Section 7.6)|PASSED|
|Sample finding to alert rule|A sample finding triggers securex-guardduty-alert-rule and an email arrives|Sample Backdoor:EC2/DenialOfService.Tcp (severity 8, finding time 2026-11-19T18:22:06Z); rule metrics (1 day): MatchedEvents 1, Invocations 1, TriggeredRules 1; email received 8:22 PM EET on 2026-11-19|PASSED|
|Containment rule|Prepared disabled without a target, or exact pattern recorded; real schema validated|Rule NOT created: the Console wizard requires a target ("Field cannot be empty"), so a rule without a target is not possible. P5 cancelled; the default bus shows only 1 rule. The pattern was tested in the EventBridge Sandbox against the sample event schema and matched. Exact JSON in Section 7.8|PASSED as the allowed alternative (pattern recorded, real schema validated). Rule itself NOT created: P6|
|No real containment|Instance security groups and profile unchanged|Instance Stopped; security group sg-0ebe6569562c0ec93, role securex-ec2-lab-role, no public IPv4 (instance details screenshot)|PASSED|
|Billing visibility|Remaining budget verified|Billing page: "You need permissions"|NOT RUN (Section 9)|
|Object Lock refusal test (from P3)|Version delete refused without bypass|Not performed in P5|NOT RUN (Section 8)|

Caveat on the sample-finding test: the sample finding proves that GuardDuty events reach EventBridge, match the alert rule and reach SNS. It does not prove detection of any real activity on securex-app-01. Sample resource IDs (placeholder instance i-99999999) do not identify the real instance. 

## **5. Macie (P3)** 

- Enabled in us-east-1 (first enabled 2026-11-12). Automated sensitive data discovery is disabled. Macie stays enabled (team decision). 

- Custom identifier: securex-demo-id-100001, regular expression SECUREX-DEMO-ID-100001. 

- Job: securex-macie-lab-job, ID 2415799d46cff66491510ed8b1f1e249, one-time, data bucket only, prefix sample-data/, sampling 100, managed identifiers excluded, Complete (2026-11-15). An earlier job (1c88dfb2aeae16acd5ba96713f241e2e) ran before sample-data/ existed, processed 0 objects and found nothing; it cannot be deleted. 

- Finding c91060b0796d61703ccad06431b26ee3: SensitiveData:S3Object/CustomIdentifier, Medium, object sample-data/securex-sample-records.txt, 3 matches. 

- No results repository is configured (Macie asks for one within 30 days, about 2026-12-12). Findings stay only in Macie. Decision deferred (Section 8). 

- Cost: job about 0 USD. Free trial for monitoring until about 2026-12-12; afterwards about 0.10 USD per bucket per month (about 0.30 USD for 3 buckets), from the AWS pricing page, not verified in Billing. 

## **6. Changes to earlier-stage resources and record corrections** 

P3 (v04): P2 key policy: P3 added one statement, AllowMacieToDecryptS3Objects (kms:Decrypt for the Macie service-linked role only). 

P4 (v05): no P1, P2 or P3 resource, policy or endpoint policy was changed. 

**P5 (v06), two changes, both made by P5:** 

1. P3 audit bucket policy: the 2 CloudTrail delivery statements were added (Section 2). Effect on later stages: CloudTrail can write only for trail securex-audit-trail. Deleting or renaming the trail breaks delivery. 

2. P2 key policy (alias/securex-data-key): in statement AllowCloudTrailEncryptLogs, the condition ArnLike aws:SourceArn was changed from arn:aws:cloudtrail:us-east-1:471565333548:trail/* to arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail. The StringLike condition on kms:EncryptionContext:aws:cloudtrail:arn stays arn:aws:cloudtrail:*:471565333548:trail/*. The key policy still has 5 statements (Enable IAM User Permissions, Allow access for Key Administrators (6 users), AllowCloudTrailEncryptLogs, AllowCloudTrailDescribeKey, AllowMacieToDecryptS3Objects); the other 4 are unchanged. Full policy JSON was pasted by P5 and is in P5's records; P2 v03.1 holds the earlier text. Effect: only the real trail can use the key for CloudTrail encryption. A new trail with another name needs this condition changed again. 

No P1 resource, no P4 resource and no IAM role or inline policy was changed by P5. No permission was widened. No VPC endpoint was added (CONFIRMED: exactly 3 VPC endpoints exist: S3 gateway, ssm, ssmmessages). The SNS topic ARN now exists as referenced by securex-ir-containment-policy (policy unchanged). 

Decision change recorded: P5 first recommended that the trail be single-region and then set Multi-region = Yes, because the first copy of management events is free (the Console review showed no additional charges). Team-visible, USER-CONFIRMED. 

Record correction (v05, kept): VPC ID. The Console shows vpc-07c8cce40b4f09fcc (confirmed again by the Flow Log). Older records show vpc-07c8cce4eb4fe9fcc. Use the Console value. 

## **7. Stage P5 record (resources created and decisions)** 

### **7.1 SNS** 

|**Item**|**Value**|
|---|---|
|Topic|securex-security-alerts, arn:aws:sns:us-east-1:471565333548:securex-security-alerts, Standard, encryption off, 4 project tags (Owner=P5)|
|Subscription|arn:aws:sns:us-east-1:471565333548:securex-security-alerts:edb438fd-03f2-4036-ab68-f5033b1eaa9b, protocol Email, status Confirmed. Endpoint: the team's shared email (masked here: <TEAM-EMAIL>)|
|Test message|Received 2026-11-18 11:45 PM EET|
|Access policy (final)|2 statements: the default statement __default_statement_ID (Principal AWS *, SNS:Publish, RemovePermission, SetTopicAttributes, DeleteTopic, ListSubscriptionsByTopic, GetTopicAttributes, AddPermission, Subscribe, Resource the topic ARN, Condition StringEquals AWS:SourceAccount 471565333548) and AllowEventBridgePublish below|

```
{
  "Sid": "AllowEventBridgePublish",
  "Effect": "Allow",
  "Principal": { "Service": "events.amazonaws.com" },
  "Action": "sns:Publish",
  "Resource": "arn:aws:sns:us-east-1:471565333548:securex-security-alerts"
}
```

The AllowEventBridgePublish statement has no Condition block on purpose: per AWS documentation, EventBridge topic policies cannot use Condition blocks. Delivery was proven by the email from the sample finding. The Lambda role of P6 can publish through its own identity policy (AllowPublishAlertsToSNS); the default statement covers principals of this account only through the SourceAccount condition, so P6 should confirm that a Lambda publish succeeds and record it. 

### **7.2 Log groups** 

|**Log group**|**ARN**|**Config**|
|---|---|---|
|/aws/securex/vpc-flowlogs|arn:aws:logs:us-east-1:471565333548:log-group:/aws/securex/vpc-flowlogs:*|Standard, retention 1 week, project tags (USER-CONFIRMED)|
|/aws/securex/cloudtrail|arn:aws:logs:us-east-1:471565333548:log-group:/aws/securex/cloudtrail:*|Standard, retention 1 week, project tags (USER-CONFIRMED)|

The account lists 3 log groups in total. The third is not ours and was not identified (UNKNOWN). 

### **7.3 VPC Flow Log** 

|**Item**|**Value**|
|---|---|
|Flow log ID|fl-08004b79784c17f86, Active|
|Resource|vpc-07c8cce40b4f09fcc (securex-vpc)|
|Filter / aggregation|Traffic type All, maximum aggregation interval 10 minutes, default format. Reason: All is needed to see accepted and rejected traffic for the lab; 10 minutes is the cheaper, standard-cost choice with enough resolution for a proof of concept|
|Destination|CloudWatch Logs /aws/securex/vpc-flowlogs, role arn:aws:iam::471565333548:role/securex-vpc-flowlogs-role (unchanged)|
|Created|Wed 2026-11-18 23:53:05 EET (21:53:05 UTC)|
|Tags|4 project tags (Owner=P5) plus Name=securex-vpc-flowlog (USER-CONFIRMED)|
|Evidence|Section 4. 262.58 KB stored at the time of the check|

### **7.4 CloudTrail**

|**Item**|**Value**|
|---|---|
|Trail|securex-audit-trail, arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail|
|Scope|Multi-region Yes (decision change, Section 6). Management events Read and Write. Data events, Insights and Network events NOT configured. No unrestricted S3 data events|
|Storage|Audit bucket securex-audit-471565333548-top1team, no log prefix (objects under AWSLogs/471565333548/CloudTrail/...)|
|Log file validation|Enabled (last validation delivery 2026-11-19 12:25:23 EET)|
|Encryption|SSE-KMS, key arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9 (the Console alias column shows "-" because the key was selected by ARN; display only)|
|CloudWatch Logs|Log group /aws/securex/cloudtrail, role arn:aws:iam::471565333548:role/securex-audit-cloudtrail-role (unchanged)|
|SNS notification|Disabled|
|Tags|4 project tags (the first entry "Securex" was corrected to SecureX)|
|Last log file delivered|2026-11-19 13:06:00 EET|

### **7.5 Instance restart test**

The instance was started about 2026-11-20 02:28 EET (00:28 UTC) to generate real traffic for the Flow Logs test and stopped about 02:37 EET (the stop time is user-reported, approximate). Running time about 9 minutes, cost about 0.002 USD at 0.0104 USD/hr (estimate). The instance is STOPPED now. Security group sg-0ebe6569562c0ec93, role securex-ec2-lab-role, private IP 10.60.10.59 and no public IPv4 are unchanged. It has not been started again since. The EBS volume charges continue. 

### **7.6 GuardDuty**

|**Item**|**Value**|
|---|---|
|Detector ID|7ad0f9eac689c5327bb65de5f0cf591f (us-east-1), enabled 2026-11-19|
|Enabled|Foundational GuardDuty|
|Not enabled (CONFIRMED on the Protection Plans page and the Malware page)|AI Protection, S3 Protection, Lambda Protection, EKS Audit Logs, Runtime Monitoring (EKS, ECS, EC2 and Infrastructure), RDS Data Activity Monitoring, RDS Protection, Malware Protection for EC2 (GuardDuty-initiated scan), Malware Protection for S3, AWS Backup protection|
|How it was set up|The first wizard click was "Enable all GuardDuty features"; the optional plans were then switched off in the Confirm dialog. The final state above was checked afterwards|
|Tags|4 project tags (USER-CONFIRMED)|
|Trial and cost|The page showed a 30-day free trial; the trial end is about 2026-12-19 (estimate from the enable date). Pricing used: management events 4 USD per million, flow and DNS analysis 1.00 USD per GB for the first tier (from the AWS pricing page at the time, not re-verified). Team cost cap approved: 3 USD (USER-CONFIRMED)|
|Findings|The Findings page holds 479 findings, all labelled [SAMPLE]. Do NOT generate sample findings again. No real finding was seen|

GuardDuty foundational analysis does not depend on our trail or Flow Logs. 

### **7.7 EventBridge alert rule (created)**

|**Item**|**Value**|
|---|---|
|Rule|securex-guardduty-alert-rule, arn:aws:events:us-east-1:471565333548:rule/securex-guardduty-alert-rule, default bus, Enabled, 4 project tags (CONFIRMED by screenshot)|
|Target|SNS topic securex-security-alerts|
|Metrics|Last 1 day: MatchedEvents 1, Invocations 1, TriggeredRules 1, FailedInvocations no data|

```
{
  "source": ["aws.guardduty"],
  "detail-type": ["GuardDuty Finding"],
  "detail": {
    "severity": [{ "numeric": [">=", 7] }]
  }
}
```

Note: the pattern matches findings of any resource type with severity 7 or higher (not only instances). 

### **7.8 EventBridge containment rule (NOT created: handed to P6)**

The Console wizard requires a target at "Select target(s)" (message "Field cannot be empty"), so a rule without a target cannot be created. P5 clicked Cancel and nothing was created (default bus shows only securex-guardduty-alert-rule). Planned name stays securex-guardduty-containment-rule. Pattern (tested in the Sandbox against the real sample event schema: matched): 

```
{
  "source": ["aws.guardduty"],
  "detail-type": ["GuardDuty Finding"],
  "detail": {
    "resource": { "resourceType": ["Instance"] },
    "severity": [{ "numeric": [">=", 7] }]
  }
}
```

P6 creates the rule when the Lambda securex-ir-containment exists (target = the Lambda), with 4 project tags (Owner=P6). If P6 wants to create it earlier, create it with State Disabled and a safe target (for example the Lambda with DRY_RUN=true). Do not enable live containment without team approval. 

### **7.9 Real GuardDuty event fields for P6 validation**

Taken from the sample-finding event email (SNS delivers the raw event). Real events use the same schema; values below are placeholders from the sample. 

|**Path**|**Notes**|
|---|---|
|version, id, time, region, account|top-level, version "0"|
|detail-type|"GuardDuty Finding"|
|source|"aws.guardduty"|
|resources|empty array [] (do not read the instance from here)|
|detail.schemaVersion, accountId, region, partition|"2.0"; check accountId = 471565333548 and region = us-east-1|
|detail.id, detail.arn, detail.type, detail.title, detail.description, detail.createdAt, detail.updatedAt|arn form: arn:aws:guardduty:us-east-1:471565333548:detector/<detector-id>/finding/<finding-id>|
|detail.severity|number (for example 8)|
|detail.resource.resourceType|"Instance" for instance findings|
|detail.resource.instanceDetails.instanceId|sample value i-99999999 (placeholder). The real lab instance is i-07186296bb6722f1e|
|detail.resource.instanceDetails.instanceType, instanceState, tags|tags is an ARRAY of {key, value} objects, not a map|
|detail.resource.instanceDetails.iamInstanceProfile.arn, id|instance profile|
|detail.resource.instanceDetails.networkInterfaces[]|networkInterfaceId, vpcId, subnetId, securityGroups[], privateIpAddress, publicIp|
|detail.service.additionalInfo.sample|true for sample findings. The Lambda must treat sample events as non-actionable or DRY_RUN only|
|detail.service.action.actionType|for example NETWORK_CONNECTION|

The Lambda must still compare the instance ID, VPC and tags with the approved values and fail closed on any mismatch. Sample IDs never match the real instance, so a sample finding cannot trigger a real containment. 

## **8. Open work for later stages, by owner** 

|**Task**|**Owner**|**Before next stage?**|
|---|---|---|
|Create securex-guardduty-containment-rule (pattern in Section 7.8) with the Lambda as target (State Disabled until team approval) and 4 project tags. Test live integration only with approval|P6|NO (needs the Lambda)|
|Lambda integration steps: create securex-ir-containment (DRY_RUN=true), grant EventBridge permission to invoke it (rule target creation does this in the Console), confirm sns:Publish from the Lambda works with the topic policy, validate the event fields in Section 7.9, log group /aws/lambda/securex-ir-containment|P6|NO|
|Narrow ModifyNetworkInterfaceAttribute and DisassociateIamInstanceProfile in securex-ir-containment-policy to the real ENI/instance ARNs (IDs in Section 10; include the quarantine security group as a resource for ModifyNetworkInterfaceAttribute; verify in IAM docs). Inline on securex-ir-lambda-role|P6 edits it|NO|
|Profile association ID (iip-assoc-...) is NOT RECORDED: the Lambda reads it at run time with DescribeIamInstanceProfileAssociations (allowed in the policy)|P6|NO|
|Optional: permissions boundary on securex-ec2-lab-role; decision on Environment=Project tag conditions in IAM and the Lambda|P6 decides|NO|
|SSM interface endpoints: keep or delete decision NOT DECIDED (they still exist and charge about 0.02 USD/hr together). Delete when Session Manager is not needed; recreate temporarily if needed|Any teammate / P6 (not assigned)|NO|
|Check the real remaining budget: P5 cannot open Billing ("You need permissions"). Either the account root activates "IAM user and role access to Billing information" once (Account settings), or a teammate with access sends a Bills screenshot|Account root holder / any teammate|NO (but do it before turning paid items back on)|
|Closing table (Section 9): at the end of the project, close everything that charges money and record it; reopen only if needed|Whoever cleans up / P6 final|NO|
|Test that Object Lock refuses version deletion for a user with s3:DeleteObjectVersion but without s3:BypassGovernanceRetention, on a new object within its 1-day retention|Any teammate|NO|
|Decide on a Macie results repository (S3 bucket plus KMS permissions) before about 2026-12-12, or accept that findings stay only in Macie|P3 decides and does it|NO|
|Clean up demo/p4-write-test.txt (lock ended about 2026-11-17 15:14 UTC)|Whoever cleans up|NO|
|Identify or ignore the third log group in the account (not ours) and the two Flow Log streams eni-0e7449fa0a0e5fea1 and eni-02c81ab027157cc6a (NODATA only; owner not identified)|Any teammate|NO|

Done by P5 (no longer open): SNS topic and subscription, log groups, Flow Logs, audit bucket policy, trail with SSE-KMS and CloudWatch, key-policy SourceArn tightening, GuardDuty review and enable, alert rule, validation tests, containment pattern and real schema fields for P6. Accepted by team decision (USER-CONFIRMED): P6 does the items marked for it when it needs them. No acceptance field has to be filled. 

## **9. Cost and cleanup** 

Cost approvals recorded by P5 (USER-CONFIRMED, team approved): VPC Flow Logs, CloudTrail with CloudWatch Logs integration, GuardDuty foundational (cap 3 USD). Prices below are from the AWS pricing pages / Console reviews seen at the time and are NOT verified in Billing. 

|**Resource**|**Price**|**Status / planned deletion**|
|---|---|---|
|KMS customer managed key|about 1.00 USD per month (not re-checked)|Until project end; see cleanup order|
|Macie|about 0.30 USD per month after the free trial ends (about 2026-12-12), not verified in Billing|Disable when no longer needed|
|EC2 t3.micro (securex-app-01)|0.0104 USD/hr (Console, Linux On-Demand)|STOPPED. P5 restart test about 9 minutes, about 0.002 USD (estimate). P4 run time was not recorded|
|EBS vol-0405c380c4b931648, 8 GiB|Not verified|Charges while the instance is stopped; deleted when the instance is terminated|
|securex-ssm-vpce and securex-ssmmessages-vpce|0.01 USD/hr per endpoint per AZ (0.02/hr pair, about 0.48/day) plus data processing|STILL EXIST. Estimated cost so far about 2.4 USD (about 236 endpoint-hours since 2026-11-16, calculated by P5 from the creation times, estimate). About 0.48 USD per additional day. Keep-or-delete NOT DECIDED|
|VPC Flow Log fl-08004b79784c17f86|Vended logs about 0.50 USD per GB (first 10 TB) plus CloudWatch storage about 0.03 USD per GB-month. Estimated under 1 USD for the project (262.58 KB stored at the check)|Active while the VPC is in use. Planned: delete at project end, before the key is scheduled for deletion|
|CloudTrail securex-audit-trail|First copy of management events: free (Console review: no additional charges). CloudWatch Logs ingestion and storage of the trail events are paid. Cost cap approved 2 USD|Logging while it exists. Planned: stop logging when the project is done; delete before the key is scheduled for deletion|
|GuardDuty (foundational)|30-day free trial (about 2026-11-19 to 2026-12-19, estimate); afterwards management events 4 USD per million and 1.00 USD per GB flow and DNS analysis. Cap approved 3 USD|Enabled. Decide Suspend or Disable depending on P6 needs|
|CloudWatch Logs (2 groups, 1-week retention), SNS, EventBridge rule|Negligible at this volume|Delete at the end|
|S3 storage and KMS requests|negligible|-|

**Closing table: team rule (USER-CONFIRMED by P5 during the stage): everything opened that charges money is closed at the end and recorded in the handoff; it is reopened later only if needed or if P6 needs it.** Nothing in this table has been closed yet (Status as of 2026-11-21). 

|**Item**|**How to close**|**How to reopen**|**Status**|
|---|---|---|---|
|VPC Flow Log fl-08004b79784c17f86|VPC console: select the flow log, Actions, Delete flow log. The log group and the role stay|Create flow log: All, 10 minutes, destination CloudWatch Logs /aws/securex/vpc-flowlogs, role securex-vpc-flowlogs-role, default format, tags|OPEN (running)|
|Trail securex-audit-trail|CloudTrail: Stop logging (settings stay). Final cleanup: delete the trail before scheduling the key for deletion|Start logging|OPEN (logging)|
|GuardDuty detector 7ad0f9eac689c5327bb65de5f0cf591f|Decide: Suspend (keeps settings) or Disable (clears them). P6 needs real rule integration, so keep it until P6 finishes|Enable foundational only; keep the optional plans off|OPEN (enabled)|
|SSM endpoints vpce-0d72bd76097f7176b and vpce-0ffa942b38f9dac6d|Delete both when Session Manager is not needed|Recreate temporarily (same names, subnet-02c5eb0d5e99f95d3, securex-endpoints-sg, Private DNS on, tags)|OPEN (existing; decision NOT DECIDED)|
|Alert rule and SNS topic|Deleted in the final cleanup (the topic is referenced by the containment policy and the rules)|Recreate with the names, JSON and policy in this record|OPEN (kept for P6 testing)|

Cleanup notes: 

- Do not delete or schedule deletion of alias/securex-data-key before all 3 buckets are emptied (all versions and delete markers) and CloudTrail, Flow Logs and the EC2 root volume no longer use it. The trail and Flow Logs must be deleted first. 

- Emptying a bucket: Show versions, select all versions and delete markers, Delete, type permanently delete. Locked versions need the 1-day wait or an administrator with s3:BypassGovernanceRetention. The audit bucket now holds CloudTrail objects and digests (no Object Lock). 

- Disable Macie when it is no longer needed. Remove the Macie key-policy statement only after Macie is disabled. 

- Order for the whole project: Lambda and EventBridge rules (P6, P5), EC2 and interface endpoints (P4), trail and Flow Logs (P5), buckets (P3), key (P2, 7-30 day wait), roles, then P1 network resources. 

## **10. Existing resources to reuse** 

Attach P2 handoff v03.1 (with the errata after P4 and P5) with this record: it holds the full IAM and KMS record and the preserved P1 record. 

|**Resource**|**ID / ARN**|**Note**|
|---|---|---|
|KMS key alias/securex-data-key|arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9|Rotation enabled. Key policy: 5 statements (SourceArn tightened by P5)|
|securex-ec2-lab-role (role and instance profile, same name)|arn:aws:iam::471565333548:role/securex-ec2-lab-role ; instance-profile/securex-ec2-lab-role|Attached to securex-app-01. S3: ListBucket on demo/*, Get/PutObject on demo/* of the data bucket; KMS Decrypt, DescribeKey, GenerateDataKey* on the project key; AmazonSSMManagedInstanceCore. No delete-version, no bypass|
|securex-ir-lambda-role|arn:aws:iam::471565333548:role/securex-ir-lambda-role|For P6. Inline securex-ir-containment-policy (5 statements, P2 v03.1 Section 4.2), not changed by P5|
|securex-vpc-flowlogs-role; securex-audit-cloudtrail-role|arn:aws:iam::471565333548:role/securex-vpc-flowlogs-role ; role/securex-audit-cloudtrail-role|Used by the Flow Log and the trail. Unchanged. No logs:CreateLogGroup|
|securex-vpc|vpc-07c8cce40b4f09fcc, 10.60.0.0/16|No IGW, no NAT|
|Subnets|subnet-02c5eb0d5e99f95d3 (securex-app-private-a, us-east-1a); subnet-0d02b1a95201a05a4 (securex-data-private-b, us-east-1b)|No public IPv4. Instance is in the app subnet|
|Route tables|rtb-0e7d52f3d6dbbaf8e (app); rtb-01040956554cb519b (data)|Local plus S3 prefix list route to the gateway endpoint|
|Security groups|sg-0ebe6569562c0ec93 (securex-workload-sg); sg-0af5506348f7b03e2 (securex-endpoints-sg); sg-00b87fbe2fbe9501c (securex-quarantine-sg)|Workload: no inbound, outbound 443 to the endpoints SG and the S3 prefix list. Endpoints: 443 from workload SG. Quarantine: empty, for P6|
|S3 gateway endpoint|vpce-02d057aac2583f6a4 (securex-s3-gateway-vpce)|Policy allows only the data bucket: GetBucketLocation and ListBucket on the bucket, GetObject and PutObject on demo/*|
|Instance securex-app-01|i-07186296bb6722f1e; ENI eni-065813b17cc729f31; private IP 10.60.10.59; volume vol-0405c380c4b931648; AMI ami-096ef200a877f36af; t3.micro; AZ us-east-1a|STOPPED. AutoContain=true. Original SG sg-0ebe6569562c0ec93. IMDSv2 required. No key pair, no public IPv4. Profile securex-ec2-lab-role. Launched 2026-11-16 16:02:44 EET (P4)|
|SSM interface endpoints|vpce-0d72bd76097f7176b (ssm); vpce-0ffa942b38f9dac6d (ssmmessages)|Exist, charging (Section 9)|
|SNS topic|arn:aws:sns:us-east-1:471565333548:securex-security-alerts|P5. Subscription confirmed (Section 7.1)|
|Log groups|/aws/securex/vpc-flowlogs ; /aws/securex/cloudtrail (ARNs in Section 7.2)|P5. Retention 7 days|
|VPC Flow Log|fl-08004b79784c17f86|P5. Active|
|Trail|arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail|P5. Logging|
|GuardDuty detector|7ad0f9eac689c5327bb65de5f0cf591f|P5. Foundational only|
|Alert rule|arn:aws:events:us-east-1:471565333548:rule/securex-guardduty-alert-rule|P5. Enabled, default bus|

Not existing (P6 creates): securex-guardduty-containment-rule, Lambda securex-ir-containment, /aws/lambda/securex-ir-containment, bus securex-ir-test-events, rule securex-lab-containment-test-rule. 

## **11. Next owner and ready-to-copy context for P6** 

Next owner: P6 [NAME] (team assignment pending). Required attachments: this record (v06), P2 handoff v03.1 (with errata after P4 and P5) and the P6 Task Sheet. Handoff reviewed: [YES/NO]. 

```
HANDOFF CONTEXT
```

```
I am P6, [ENTER YOUR NAME]. My IAM username is [ENTER YOUR IAM USERNAME].
Attached handoff version: v06 (also attached: P2 handoff v03.1 with errata
after P4 and P5, and the P6 Task Sheet). Previous stage owner: Youssef (P5),
status READY FOR NEXT STAGE with documented deferred work. Earlier stages are
closed (team decision): do not wait for anyone and do not ask another owner.
If you need a change to any earlier-stage resource (P1, P2, P3, P4 or P5),
make it yourself and record it in your handoff.
```

```
Completed and verified: P1 network; P2 KMS key and 4 service roles; P3 buckets
(data, evidence, audit) with Object Lock, bucket policies and Macie; P4
instance securex-app-01 with all workload tests PASSED; P5 SNS topic and
confirmed email subscription, log groups, VPC Flow Log, CloudTrail with
SSE-KMS and CloudWatch, GuardDuty foundational, alert rule with a sample
finding delivered by email (v06 Section 4).
```

```
Existing resources I must reuse (details in Section 10):
- VPC securex-vpc vpc-07c8cce40b4f09fcc. Check it against the Console.
- Instance i-07186296bb6722f1e (STOPPED), tag AutoContain=true, ENI
  eni-065813b17cc729f31, private IP 10.60.10.59, original SG
  sg-0ebe6569562c0ec93, quarantine SG sg-00b87fbe2fbe9501c (empty).
- Role securex-ir-lambda-role with inline securex-ir-containment-policy.
- SNS topic arn:aws:sns:us-east-1:471565333548:securex-security-alerts
  (subscription Confirmed).
- GuardDuty detector 7ad0f9eac689c5327bb65de5f0cf591f (foundational only).
- Rule securex-guardduty-alert-rule (alert to SNS, severity >= 7).
- Trail securex-audit-trail, Flow Log fl-08004b79784c17f86 (both running).
- SSM interface endpoints vpce-0d72bd76097f7176b and vpce-0ffa942b38f9dac6d
  still exist (about 0.02 USD/hr together). Keep-or-delete: NOT DECIDED.
Deferred tasks assigned to my stage (Section 8): create securex-guardduty-
containment-rule (exact pattern in Section 7.8; the Console requires a target,
so it needs the Lambda), Lambda integration, narrow the containment policy,
read the profile association ID at run time, closing table at the end.
Known failures or blockers: none. Containment rule NOT created (Console
requires a target). NOT RUN: protected-version-deletion test; Billing check
(no permission: "You need permissions"). Real remaining budget UNKNOWN.
The instance is stopped: start it only if a test needs it, and record the cost.
Changes P5 made to earlier stages: audit bucket policy (3 statements) and the
key policy SourceArn (Section 6).
Referenced policy/evidence files: none attached; policies are in Sections 2,
6 and 7, P2 v03.1 and the P6 Task Sheet.
```

```
Review the attachments first. Identify missing or conflicting information.
Then give the first 3-5 steps.
```
