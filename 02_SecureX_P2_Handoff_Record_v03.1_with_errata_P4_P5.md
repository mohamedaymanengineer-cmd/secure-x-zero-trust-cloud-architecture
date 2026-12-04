SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

# **SecureX Stage P2 Handoff Record: IAM & KMS (v03.1)** 

Stage P2 · Owner: Ahmed Ehab (IAM user: Ahmed-Ehab) · Date: 2026-10-24 · Supersedes v03 (v03 text is preserved below, corrections are listed in the v03.1 change log) · Status: **READY FOR NEXT STAGE (P3)** , pending acceptance of the deferred work in Section 8 by the P3-P6 owners. **P2 is CLOSED by team decision (USER-CONFIRMED): no further P2 work. The owner who needs a change to a P2 resource makes it and records it in their own handoff.** 

Status labels: CONFIRMED (seen in Console), USER-CONFIRMED (stated by owner), PLANNED, DEFERRED, UNKNOWN, FAILED, NOT RUN. 

|**Field**|**Value**|
|---|---|
|Project|Secure-X Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 team)|
|AWS account / region|471565333548 / us-east-1 (N. Virginia)|
|Resource prefix / suffix|securex / top1team (digit 1)|
|Tags|Project=SecureX, Environment=Project, Owner=P2, ManagedBy=Console|
|Budget|USD 50 max, about 40 days|
|Previous stage|P1 (Mohamed Ayman), READY FOR NEXT STAGE, handoff v02|



### **0. v03.1 change log (review of 2026-10-24)** 

v03.1 corrects the record against what the Console actually shows. The PDF circulated as "v03 updated" had garbled headings (font conversion errors), scrambled page layout and statements that no longer matched AWS. This version re-issues the full record cleanly. No AWS resource was changed to produce v03.1, except one tag key correction on securex-ir-lambda-role (change log item 5); everything else only records verified state. 

|**#**|**Item**|**Earlier text**|**Verified state (v03.1)**|**Evidence**|
|---|---|---|---|---|
|1|Containment<br>policy status|PROPOSED, NOT<br>APPLIED; IAM still has<br>the v03 version|**APPLIED.**The inline policy in IAM already has all 5<br>statements of Section 4.2 (the last 2 statements were<br>added after the first v03 text). CloudTrail shows the<br>PutRolePolicy call by Ahmed-Ehab (MFA) at 2026-10-24<br>16:40:31 UTC (19:40 UTC+03:00). P6 agreed to keep the<br>two added statements (USER-CONFIRMED, relayed by<br>the team).|CONFIRMED: IAM role<br>Permissions JSON<br>view; CloudTrail Event<br>history|
|2|SNS resource in<br>containment<br>policy|"v03 in IAM now" was<br>read as<br>securex-securityalerts|IAM has**securex-security-alerts**(hyphenated). The<br>missing hyphen was a line-wrap artifact in the PDF text, not<br>an error in AWS. The topic itself does not exist yet (P5).|CONFIRMED: policy<br>JSON|
|3|Policy type and<br>rollback|"customer managed";<br>roll back from Policy<br>versions|securex-ec2-workload-policy and<br>securex-ir-containment-policy are**Customer inline**<br>policies. Inline policies have no Policy versions, so that<br>rollback does not exist. Rollback = paste the JSON in<br>Appendix A (recovered from CloudTrail Event history).|CONFIRMED: role<br>Permissions tab shows<br>type Customer inline|
|4|Key ARN and<br>region|ARN and CloudTrail<br>SourceArn appeared<br>as us-east1|Console shows us-east-1 everywhere (key ARN and the<br>SourceArn condition). The missing hyphen came from PDF<br>text extraction at line breaks.|CONFIRMED: KMS<br>General configuration<br>and Key policy|



Page 1 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

|**#**<br>5|**Item**<br>Tags on P1<br>resources|**Earlier text**<br>Not recorded|**Verified state (v03.1)**<br>Only one value exists per key in us-east-1:<br>Project=SecureX, Environment=Project,<br>ManagedBy=Console, Owner in {P1, P2}. KMS key has 4<br>tags; VPC, both subnets and both route tables have 5; the<br>three security groups and the S3 gateway endpoint were<br>opened one by one and each has Project, Environment,<br>Owner=P1, ManagedBy and Name. The Tags tab of<br>securex-ec2-lab-role, securex-vpc-flowlogs-role and<br>securex-audit-cloudtrail-role shows Project=SecureX,<br>Environment=Project, Owner=P2, ManagedBy=Console<br>(CONFIRMED). securex-ir-lambda-role: its second tag key<br>was found displayed as 'Environmen' (typo).**Corrected to**<br>**Environment=Project on 2026-10-24**in Manage tags<br>(CONFIRMED: Tags tab after the Tags updated message).<br>This is a change to a P2 resource made by a team<br>member; P2 is closed, so no acknowledgement is needed.|**Evidence**<br>CONFIRMED: Tag<br>Editor and each<br>resource's Tags tab|
|---|---|---|---|---|
|6|Permissions<br>boundary|Not recorded|Not set on securex-ec2-lab-role or securex-ir-lambda-role.|CONFIRMED: role<br>Permissions tab|
|7|Policies matching<br>the record|-|Key policy (4 statements), securex-ec2-workload-policy<br>and the S3 gateway endpoint policy (suffix top1team in<br>both statements) match the JSON in this record.|CONFIRMED: Console<br>JSON|
|8|Version label|v03 on every page|Renamed v03.1; Section 11 context updated to reference<br>v03.1.|-|
|9|Rotation, logging<br>roles, instance<br>profile|Not re-checked|Automatic rotation enabled (365 days, next rotation<br>2027-10-24). securex-vpc-flowlogs-policy and<br>securex-audit-cloudtrail-policy (inline) match Section 4.<br>Role creation times match CloudTrail. Instance profile ARN<br>arn:aws:iam::471565333548:instance-profile/securex-ec2-l<br>ab-role.|CONFIRMED: KMS<br>rotation tab; IAM role<br>pages|
|10|History and<br>rollback JSON|Earlier policy JSON not<br>preserved|CloudTrail Event history (87 events, 2026-10-24) holds<br>every PutRolePolicy and PutKeyPolicy call, all by<br>Ahmed-Ehab with MFA. Workload policy: 11:45Z, 14:23Z.<br>Containment policy: 11:48Z, 14:26Z, 16:40Z. Key policy:<br>14:29Z (4 statements). Earlier JSON is in Appendix A.|CONFIRMED:<br>event_history.json|
|11|P2 closure|P2 work expected to<br>continue (Macie<br>statement, narrowing,<br>SourceArn)|Team decision: P2 is closed. Later owners make the<br>changes they need on P2 resources (key policy, IAM<br>policies) when they need them, and record each in their<br>own handoff.|USER-CONFIRMED|



Not re-checked in v03.1: the budget figure (about USD 48.50 remains an estimate; no Billing evidence). 

### **1. Approved global changes (preserved from v02)** 

- Tag change: Environment=Project replaces Environment=Lab for all resources in P1-P6, IAM tag conditions and P6 Lambda tag checks. 

- Paid Session Manager interface endpoints (securex-ssm-vpce, securex-ssmmessages-vpce) were created and deleted in P1 to avoid USD 0.02/hr idle charges. They stay DEFERRED. Any teammate (P4 for Session Manager testing, P6 for containment testing) may recreate them temporarily using subnet-02c5eb0d5e99f95d3, securex-endpoints-sg (sg-0af5506348f7b03e2), Private DNS enabled, and must delete them after testing. securex-kms-vpce is DEFERRED and only needed if direct KMS API calls from EC2 are introduced. 

### **2. Resources provisioned in P2** 

Page 2 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

|**Name**|**Type**|**ID / ARN**|**Key configuration**|
|---|---|---|---|
|alias/securex-data-key|KMS<br>customer<br>managed key<br>(symmetric)|Key ID 2a0d76fd-b87f-4cac-81e2-7c273436d6c9;<br>ARN arn:aws:kms:us-east-1:471565333548:<br>key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9|Automatic rotation enabled;<br>Root plus 6 named key<br>administrators; CloudTrail<br>statements added (Section 3)|
|securex-ec2-lab-role|IAM role|arn:aws:iam::471565333548:<br>role/securex-ec2-lab-role|EC2 trust; AmazonSSMManag<br>edInstanceCore plus<br>securex-ec2-workload-policy<br>(inline); max session 1 hour;<br>created 2026-10-24 14:42<br>(UTC+03:00)|
|securex-ec2-lab-role|IAM instance<br>profile|arn:aws:iam::471565333548:<br>instance-profile/securex-ec2-lab-role|CONFIRMED (P2 screenshot;<br>ARN re-confirmed in v03.1 on<br>the role summary page)|
|securex-ir-lambda-role|IAM role|arn:aws:iam::471565333548:<br>role/securex-ir-lambda-role|Lambda trust; AWSLambdaBa<br>sicExecutionRole plus<br>securex-ir-containment-policy<br>(inline)|
|securex-vpc-flowlogs-role|IAM role|arn:aws:iam::471565333548:<br>role/securex-vpc-flowlogs-role|VPC Flow Logs trust; scoped to<br>the CloudWatch flow logs log<br>group|
|securex-audit-cloudtrail-role|IAM role|arn:aws:iam::471565333548:<br>role/securex-audit-cloudtrail-role|CloudTrail trust; scoped to the<br>CloudWatch CloudTrail log<br>group|



**Instance profile name:** the P2 prompt targeted securex-ec2-lab-profile. The Console generated securex-ec2-lab-role (same as the role), so P4 must select securex-ec2-lab-role in the Launch wizard. Tags (Project=SecureX, Environment=Project, Owner=P2, ManagedBy=Console) on the KMS key are CONFIRMED (Tag Editor); on securex-ec2-lab-role, securex-vpc-flowlogs-role and securex-audit-cloudtrail-role they are CONFIRMED (Tags tab); securex-ir-lambda-role is CONFIRMED after a key typo (Environmen) was corrected to Environment. 

### **3. KMS key and administration** 

- Key type: symmetric, customer managed. Alias: alias/securex-data-key. Automatic rotation: enabled (annual). 

- Anti-lockout: the key policy keeps the account root principal with kms:* (this also lets IAM policies grant key usage) and names the 6 administrators: Ahmed-Ehab, Donia-Elmasry, Ghada-AboElfadl, Rana-Abdelsalam, mohamed-ayman, Youssef-Salem. 

- Administration vs usage: the administrators statement contains management actions only, with no Encrypt/Decrypt/GenerateDataKey. Limitation: because the root statement delegates to IAM and all 6 users hold AdministratorAccess, they can also use the key through IAM. Separation is complete for the service roles, not for the team admins. 

- Not included yet: a Macie statement (see Section 8; it needs the Macie service-linked role to exist first). 

Current key policy (CONFIRMED against the Console Key policy tab on 2026-10-24; 4 statements): 

```
{
  "Id": "key-consolepolicy-3",
  "Version": "2012-10-17",
```

- `"Statement": [ {` 

```
      "Sid": "Enable IAM User Permissions",
```

```
      "Effect": "Allow",
```

```
      "Principal": {
```

```
        "AWS": "arn:aws:iam::471565333548:root"
```

```
      },
```

```
      "Action": "kms:*",
```

> `"Resource": "*"` 

```
    },
```

Page 3 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

```
    {
      "Sid": "Allow access for Key Administrators",
      "Effect": "Allow",
      "Principal": {
        "AWS": [
          "arn:aws:iam::471565333548:user/Ahmed-Ehab",
          "arn:aws:iam::471565333548:user/Donia-Elmasry",
          "arn:aws:iam::471565333548:user/Ghada-AboElfadl",
          "arn:aws:iam::471565333548:user/Rana-Abdelsalam",
          "arn:aws:iam::471565333548:user/mohamed-ayman",
          "arn:aws:iam::471565333548:user/Youssef-Salem"
        ]
      },
      "Action": [
        "kms:Create*",
        "kms:Describe*",
        "kms:Enable*",
        "kms:List*",
        "kms:Put*",
        "kms:Update*",
        "kms:Revoke*",
        "kms:Disable*",
        "kms:Get*",
        "kms:Delete*",
        "kms:TagResource",
        "kms:UntagResource",
        "kms:ScheduleKeyDeletion",
        "kms:CancelKeyDeletion",
        "kms:RotateKeyOnDemand"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AllowCloudTrailEncryptLogs",
      "Effect": "Allow",
      "Principal": {
        "Service": "cloudtrail.amazonaws.com"
      },
      "Action": "kms:GenerateDataKey*",
      "Resource": "*",
      "Condition": {
        "ArnLike": {
          "aws:SourceArn": "arn:aws:cloudtrail:us-east-1:471565333548:trail/*"
        },
        "StringLike": {
          "kms:EncryptionContext:aws:cloudtrail:arn": "arn:aws:cloudtrail:*:471565333548:trail/*"
        }
      }
    },
    {
      "Sid": "AllowCloudTrailDescribeKey",
      "Effect": "Allow",
      "Principal": {
        "Service": "cloudtrail.amazonaws.com"
      },
      "Action": "kms:DescribeKey",
      "Resource": "*"
    }
  ]
}
```

### **4. IAM roles and policies** 

Trust relationships (one dedicated service principal per role; the role list in the Console shows the same trusted entities, CONFIRMED): 

|**Role**|**Trusted service**|
|---|---|
|securex-ec2-lab-role|ec2.amazonaws.com|
|securex-ir-lambda-role|lambda.amazonaws.com|
|securex-vpc-flowlogs-role|vpc-flow-logs.amazonaws.com|
|securex-audit-cloudtrail-role|cloudtrail.amazonaws.com|



Page 4 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

Trust policies of the four roles (read from IAM > Roles > Trust relationships; all four use sts:AssumeRole and a single service principal, no user or account principals). 

#### **securex-ec2-lab-role:** 

```
{
```

```
  "Version": "2012-10-17",
```

```
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

#### **securex-ir-lambda-role:** 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

#### **securex-vpc-flowlogs-role:** 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowVpcFlowLogsTrust",
      "Effect": "Allow",
      "Principal": {
        "Service": "vpc-flow-logs.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

#### **securex-audit-cloudtrail-role:** 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowCloudTrailTrust",
      "Effect": "Allow",
      "Principal": {
        "Service": "cloudtrail.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

No aws:SourceAccount or aws:SourceArn conditions are set on these trust policies. Adding them to the Flow Logs and CloudTrail roles is optional hardening, not applied in P2. 

Permission policies of the two logging roles (read from the Console, inline policies): 

#### **securex-vpc-flowlogs-policy** (attached to securex-vpc-flowlogs-role): 

```
{
```

- `"Version": "2012-10-17",` 

- `"Statement": [` 

- `{` 

- `"Sid": "AllowPublishToCloudWatchLogs",` 

Page 5 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

```
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ],
      "Resource": "arn:aws:logs:us-east-1:471565333548:log-group:/aws/securex/vpc-flowlogs:*"
    }
  ]
}
```

**securex-audit-cloudtrail-policy** (attached to securex-audit-cloudtrail-role): 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowCloudTrailLogDelivery",
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:us-east-1:471565333548:log-group:/aws/securex/cloudtrail:*"
    }
  ]
}
```

Neither policy includes logs:CreateLogGroup, so the log groups /aws/securex/vpc-flowlogs and /aws/securex/cloudtrail must exist (created by P5) with exactly these names before the roles can deliver logs. 

#### **4.1 securex-ec2-workload-policy (Customer inline, attached to securex-ec2-lab-role)** 

Change made in P2 review: s3:ListBucket is limited to the demo/ prefix and GetBucketLocation is a separate statement (the s3:prefix condition does not apply to GetBucketLocation). No DeleteObject, DeleteObjectVersion or BypassGovernanceRetention is granted. The JSON below matches the policy in IAM (CONFIRMED 2026-10-24). 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowListDemoPrefixOnly",
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team",
      "Condition": {
        "StringLike": {
          "s3:prefix": [
            "demo/*"
          ]
        }
      }
    },
    {
      "Sid": "AllowBucketLocation",
      "Effect": "Allow",
      "Action": "s3:GetBucketLocation",
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team"
    },
    {
      "Sid": "AllowDemoPathAccessOnly",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team/demo/*"
    },
    {
      "Sid": "AllowKmsForEbsAndS3",
      "Effect": "Allow",
      "Action": [
        "kms:Decrypt",
        "kms:DescribeKey",
        "kms:GenerateDataKey*"
```

Page 6 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

```
      ],
      "Resource": "arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9"
    }
  ]
}
```

#### **4.2 securex-ir-containment-policy (Customer inline, attached to securex-ir-lambda-role)** 

**Status: APPLIED in IAM (CONFIRMED 2026-10-24).** The JSON below is the policy currently in IAM (5 statements). Statements 4 and 5 were added after the first v03 text (CloudTrail: 2026-10-24 16:40:31 UTC, Ahmed-Ehab, MFA). P6 agreed to keep them (USER-CONFIRMED, relayed by the team). P2 is closed by team decision; v03.1 is the official P2 record. 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowEC2ReadAndContainmentActions",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribeSecurityGroups",
        "ec2:ModifyNetworkInterfaceAttribute",
        "ec2:DisassociateIamInstanceProfile"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AllowEmergencyDenyOnWorkloadRoleOnly",
      "Effect": "Allow",
      "Action": [
        "iam:PutRolePolicy"
      ],
      "Resource": "arn:aws:iam::471565333548:role/securex-ec2-lab-role"
    },
    {
      "Sid": "AllowPublishAlertsToSNS",
      "Effect": "Allow",
      "Action": [
        "sns:Publish"
      ],
      "Resource": "arn:aws:sns:us-east-1:471565333548:securex-security-alerts"
    },
    {
      "Sid": "AllowReadInstanceProfileAssociation",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeIamInstanceProfileAssociations"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AllowReadWorkloadProfileAndRole",
      "Effect": "Allow",
      "Action": [
        "iam:GetInstanceProfile",
        "iam:GetRole"
      ],
      "Resource": [
        "arn:aws:iam::471565333548:instance-profile/securex-ec2-lab-role",
        "arn:aws:iam::471565333548:role/securex-ec2-lab-role"
      ]
    }
  ]
}
```

Changes since the first v03 text (all now in IAM): 

|**Statement**|**First v03 text**|**Now in IAM**|**Status**|
|---|---|---|---|
|AllowPublishAlertsToSNS|securex-security-alerts (the<br>wrapped PDF text looked like<br>securex-securityalerts)|securex-security-alerts|Name is correct. Topic does not<br>exist until P5 creates it.|



Page 7 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

|**Statement**|**First v03 text**|**Now in IAM**|**Status**|
|---|---|---|---|
|AllowReadInstanceProfileAssociation|not present|added, Resource *|Kept: P6 agreed to leave it<br>(USER-CONFIRMED, relayed).<br>Needed to find the association ID<br>before<br>DisassociateIamInstanceProfile.<br>Read-only; no resource-level<br>permissions.|
|AllowReadWorkloadProfileAndRole|not present|added, scoped to<br>securex-ec2-lab-role<br>and its profile|Kept: P6 agreed to leave it<br>(USER-CONFIRMED, relayed).<br>Used only if P6 validates the actual<br>role behind the profile.|



Notes: Resource "*" is unavoidable for the Describe actions (read-only). For ModifyNetworkInterfaceAttribute and DisassociateIamInstanceProfile it is a temporary choice because the instance and ENI IDs do not exist until P4. When narrowing, include the quarantine security group as a resource for ModifyNetworkInterfaceAttribute as well as the ENI (verify against current IAM documentation). Status: PENDING FINALIZATION (Section 8). 

The Lambda can add securexEmergencyDenyAll with iam:PutRolePolicy on securex-ec2-lab-role only. It has no iam:DeleteRolePolicy, so the deny cannot be removed automatically; removal is a manual admin action. No role deletion, no key disabling, no iam:* and no S3 delete permissions are granted. Note that iam:PutRolePolicy can write any inline policy to that role, not only the deny; a permissions boundary on securex-ec2-lab-role would limit this (optional, Section 8). 

The SNS topic securex-security-alerts does not exist yet (created in P5). The ARN is PLANNED, not confirmed. No tag-based conditions (Environment=Project) are used in the P2 policies. If the team wants them, the P6 Lambda logic and these policies must be updated together. 

### **5. Changes applied during P2 review, and rollback** 

|**Resource**|**Change**|**Reason**|**Status**|
|---|---|---|---|
|securex-ec2-workload-policy|ListBucket restricted to prefix<br>demo/*; GetBucketLocation split<br>out|Meet the demo/* only<br>requirement|USER-CONFIRMED saved;<br>JSON re-verified in IAM<br>(v03.1)|
|securex-ir-containment-policy|Removed quarantine SG<br>Authorize/Revoke statement|Least privilege; attaching the<br>SG only needs ModifyNetwor<br>kInterfaceAttribute|USER-CONFIRMED saved;<br>later versions of the policy<br>are in Section 4.2|
|securex-ir-containment-policy|Added DescribeIamInstanceProfil<br>eAssociations,<br>iam:GetInstanceProfile,<br>iam:GetRole (scoped)|Needed for profile<br>detachment and role<br>validation by P6|APPLIED 2026-10-24 16:40<br>UTC by Ahmed-Ehab<br>(CloudTrail, MFA); P6 agreed<br>to keep<br>(USER-CONFIRMED,<br>relayed)|
|alias/securex-data-key key policy|Added CloudTrail<br>GenerateDataKey* and<br>DescribeKey statements|Prepare CloudTrail KMS<br>integration required by the P2<br>prompt|CONFIRMED: 4 statements<br>in Console|
|securex-ir-lambda-role tags|Tag key Environmen corrected to<br>Environment (value Project)|Typo; P6 tag checks need<br>the exact key|DONE 2026-10-24<br>(CONFIRMED, Tags tab)|



**Rollback (corrected in v03.1).** Both policies are Customer inline policies. Inline policies have no Policy versions in IAM, so there is no version to set as default. To roll back, edit the inline policy and paste the previous JSON from Appendix A, recovered from the CloudTrail Event history of 2026-10-24. Keep the exported event_history.json as evidence, because Event history only keeps 90 days. Appendix A also contains the removed Authorize/Revoke statement on sg-00b87fbe2fbe9501c. 

Page 8 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

### **6. Verification and validation matrix** 

|**Test**|**Expected**|**Actual**|**Result**|**Evidence**|
|---|---|---|---|---|
|Key type and alias|Symmetric CMK with<br>alias/securex-data-key|Matches (re-checked<br>v03.1)|PASSED|KMS Console|
|Automatic rotation|Enabled|Enabled, period 365 days,<br>next rotation 2027-10-24<br>(re-checked v03.1)|PASSED|KMS Console, Key<br>material and rotations<br>tab|
|Anti-lockout|Root plus 6 admins present in key<br>policy|Present (re-checked<br>v03.1)|PASSED|Key policy review|
|CloudTrail key statements|4 statements saved|4 statements present,<br>us-east-1 in SourceArn|PASSED<br>(v03.1)|KMS Console, Key<br>policy tab|
|Trust boundary|4 roles each trust only their<br>designated service|Matches (trusted entities<br>seen in role list)|PASSED|IAM roles list, Trust<br>relationships|
|Logging role policies|Scoped to the two log groups only|Both inline policies match<br>Section 4; no permissions<br>boundary on the flow logs<br>role|PASSED<br>(policy review,<br>v03.1)|IAM role Permissions<br>tab|
|Workload least privilege|S3 only on demo/*, no<br>DeleteObjectVersion or<br>BypassGovernanceRetention,<br>KMS only on the project key|Matches; no permissions<br>boundary|PASSED<br>(policy review,<br>v03.1)|Policy JSON, Section<br>4.1|
|Containment least<br>privilege|No iam:*, no role deletion, no key<br>disabling, IAM change only on<br>securex-ec2-lab-role, no deny<br>removal|Matches with the 5<br>applied statements (the 2<br>added are read-only)|PASSED<br>(policy review,<br>v03.1)|Policy JSON, Section<br>4.2|
|Functional tests: Session<br>Manager login, S3 demo/<br>read/write, listing outside<br>demo/ denied, SSE-KMS<br>put, encrypted EBS boot|As described|Not executed (no EC2 yet)|NOT RUN|Requires P4|



### **7. Cost** 

- Paid resource currently active: 1 customer managed KMS key, about USD 1.00/month (USD 0.033/day). Estimated total for the remaining ~40 days: USD 1.33-1.50 plus negligible request charges (price not re-checked in Console; confirm on the KMS pricing page). 

- Remaining project budget: about USD 48.50 of USD 50.00 (estimate, not verified in Billing). Hourly resources (SSM interface endpoints): none active, USD 0.00/hr. 

- Planned operating period: until project end. Planned deletion: schedule key deletion only after all dependent resources are gone (Section 10); KMS enforces a 7-30 day waiting period. 

### **8. Deferred work** 

|**Task**|**Reason**|**Owner**|**Required before**|
|---|---|---|---|
||||**next stage?**|
|Add Macie statement to the key policy: principal|The service-linked role does|P3 (edits the key policy|NO for creating|
|arn:aws:iam::471565333548:|not exist until Macie is enabled|directly: all 6 users are|buckets; YES|
|role/aws-service-role/||key administrators)|before running|
|macie.amazonaws.com/|||the Macie job on|
|AWSServiceRoleForAmazonMacie, action kms:Decrypt|||SSE-KMS|
|only, Resource "*"|||objects|



Page 9 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

|**Task**|**Reason**|**Owner**|**Required before**<br>**next stage?**|
|---|---|---|---|
|Any further change to a P2 resource (key policy, roles,<br>inline policies) is made by the owner who needs it and<br>recorded in that owner's handoff|P2 is closed by team decision|Whoever needs it|NO|
|Narrow ModifyNetworkInterfaceAttribute and<br>DisassociateIamInstanceProfile from "*" to the actual<br>instance/ENI ARNs where supported (include the<br>quarantine SG for ModifyNetworkInterfaceAttribute)|IDs do not exist until<br>securex-app-01 is created|P4 provides IDs; P6<br>amends the policy<br>when needed|NO|
|Apply SSE-KMS with the key ARN to all 3 buckets (data,<br>evidence, audit)|Stage P3 scope|P3|Part of P3|
|Create SNS topic with the exact name<br>securex-security-alerts (or update the containment policy<br>ARN if renamed)|Containment policy references<br>it|P5|NO|
|Create the CloudWatch log groups the logging roles are<br>scoped to: /aws/securex/vpc-flowlogs and<br>/aws/securex/cloudtrail (the roles cannot create log<br>groups, so create them first)|Roles are scoped to specific<br>log groups|P5|NO|
|Enable SSE-KMS with alias/securex-data-key in the<br>trail's own settings and tighten aws:SourceArn in the key<br>policy from trail/* to the real trail ARN. Check the first<br>delivery: S3 Bucket Keys change the KMS encryption<br>context, so keep Bucket Key off on the audit bucket<br>unless tested|The CloudTrail statement<br>expects the CloudTrail<br>encryption context|P5 (edits the key policy<br>directly; P3 for the<br>Bucket Key decision)|NO|
|Do not code the Lambda to edit quarantine SG rules or to<br>remove securexEmergencyDenyAll|Permissions were removed on<br>purpose|P6|NO|
|Decide whether to add Environment=Project tag<br>conditions to IAM policies and Lambda checks|Not implemented in P2|Team decision (P6)|NO|
|Optional: permissions boundary on securex-ec2-lab-role<br>to limit what iam:PutRolePolicy could grant|Hardening (added in v03.1<br>review)|Team decision (P6)|NO|
|Run the functional tests marked NOT RUN, including the<br>P1 end-to-end connectivity test|Needs EC2|P4|NO|
|Interface endpoints (ssm, ssmmessages, optional kms),<br>only when needed, then delete|Idle cost; see Section 1|P4 or any teammate|NO|
|Agree one shared evidence folder for screenshots and<br>JSON|No evidence location is<br>recorded|Team|NO|



Next owner accepted deferral: P3 [YES/NO, to be filled by P3], P4-P6 owners [to be filled]. 

### **9. Changes to earlier-stage resources** 

None. No P1 resource (VPC, subnets, route tables, security groups, S3 gateway endpoint) was modified in P2 or in the v03.1 review. Note for later owners: the S3 gateway endpoint policy allows s3:ListBucket on the whole data bucket; IAM narrows workload listing to demo/*, so there is no conflict. P1 is closed: whoever needs an endpoint-policy edit makes it and records it in their own handoff. 

### **10. Recovery and cleanup** 

- Original settings preserved: Appendix A (earlier policy JSON recovered from CloudTrail; inline policies keep no version history) and the original v02 record. 

- Recovery prerequisite: console access by one of the 6 key administrators or the account root; the key policy keeps both. 

Page 10 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

- Do not delete or disable alias/securex-data-key, or schedule it for deletion, before: all S3 buckets using SSE-KMS are emptied or re-encrypted, CloudTrail and Flow Logs no longer use it, and the EC2 instance with the encrypted root EBS volume is terminated and snapshots handled. Objects and volumes encrypted with a deleted key cannot be recovered. 

- Delete roles only after the services using them are gone: securex-ec2-lab-role (EC2 instance), securex-ir-lambda-role (Lambda function), securex-vpc-flowlogs-role (Flow Logs), securex-audit-cloudtrail-role (trail). Delete the instance profile together with its role. 

### **11. Next owner and ready-to-copy context for P3** 

Next owner: P3 [NAME], Stage P3 (S3, Object Lock, Macie). Required attachment: this record (v03.1). Handoff reviewed: [YES/NO]. 

**HANDOFF CONTEXT** (copy after the Common Instructions and the P3 prompt) 

```
I am P3, [ENTER YOUR NAME]. My IAM username is [ENTER YOUR IAM USERNAME].
Attached handoff version: v03.1. Previous stage owner: Ahmed Ehab (P2), status READY FOR NEXT STAGE. P2 is closed: do not wait for P2; make any needed change to a P2 resource yourself and record it in your handoff.
CloudTrail and the audit bucket: P5 will deliver logs there with SSE-KMS on the trail; keep the bucket policy compatible with CloudTrail delivery, and keep Bucket Key off on the audit bucket unless tested.
Known failures or blockers: none. Open items: budget figure not verified in Billing. Do not recreate existing resources; make any needed change to P1 or P2 resources yourself and record it in your handoff.
```

### **12. Preserved P1 record (from v02, owner Mohamed Ayman, status READY FOR NEXT STAGE)** 

|**Resource**|**Type**|**ID**|**Settings**|
|---|---|---|---|
|securex-vpc|VPC|vpc-07c8cce4eb4fe9fcc|10.60.0.0/16, DNS resolution and hostnames<br>enabled, no IGW/NAT|
|securex-app-private-a|Subnet|subnet-02c5eb0d5e99f95d3|10.60.10.0/24, us-east-1a (use1-az1), no public<br>IPv4|
|securex-data-private-b|Subnet|subnet-0d02b1a95201a05a4|10.60.20.0/24, us-east-1b (use1-az2), no public<br>IPv4|
|securex-app-rt|Route table|rtb-0e7d52f3d6dbbaf8e|Associated with the app subnet; local plus S3<br>prefix list route to the gateway endpoint|
|securex-data-rt|Route table|rtb-01040956554cb519b|Associated with the data subnet; local plus S3<br>prefix list route to the gateway endpoint|
|securex-workload-sg|Security group|sg-0ebe6569562c0ec93|Inbound 0; outbound 443 to<br>securex-endpoints-sg and to pl-63a5400a (S3)|
|securex-endpoints-sg|Security group|sg-0af5506348f7b03e2|Inbound 443 from securex-workload-sg;<br>outbound 0|
|securex-quarantine-sg|Security group|sg-00b87fbe2fbe9501c|Inbound 0, outbound 0; reserved for P6<br>containment|
|securex-s3-gateway-vpce|Gateway<br>endpoint|vpce-02d057aac2583f6a4|Available; associated with both route tables; free|



Tags on all nine P1 resources were verified in v03.1 (Section 0, item 5). S3 gateway endpoint policy (as recorded in v02; the suffix top1team in both statements was re-checked in v03.1): 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
```

Page 11 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

```
      "Sid": "AllowProjectBucketMetadataAndListing",
      "Effect": "Allow",
      "Principal": "*",
      "Action": [
        "s3:GetBucketLocation",
        "s3:ListBucket"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team"
    },
    {
      "Sid": "AllowDemoObjectReadWrite",
      "Effect": "Allow",
      "Principal": "*",
      "Action": [
        "s3:GetObject",
        "s3:PutObject"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team/demo/*"
    }
  ]
}
```

P1 tests: VPC DNS check, subnet auto-assign check, route table associations, security group least-privilege rules and interface endpoint provisioning check all PASSED (user/screenshot confirmed); end-to-end workload connectivity test NOT RUN (needs EC2 in P4). Existing team access (preserved from v01): root MFA enabled (user-confirmed); six IAM users in group securex-lab-admins with AdministratorAccess: Ahmed-Ehab, Donia-Elmasry, Ghada-AboElfadl, mohamed-ayman, Rana-Abdelsalam, Youssef-Salem. 

### **Appendix A. Rollback JSON recovered from CloudTrail (2026-10-24)** 

Source: CloudTrail Event history, PutRolePolicy events by Ahmed-Ehab (MFA). Times are UTC (add 3 hours for UTC+03:00). Current versions are in Sections 4.1 and 4.2. 

**A.1 securex-ec2-workload-policy as first created (11:45:29Z): whole-bucket ListBucket/GetBucketLocation** 

```
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowListAndLocationOnProjectBucket",
      "Effect": "Allow",
      "Action": [
        "s3:ListBucket",
        "s3:GetBucketLocation"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team"
    },
    {
      "Sid": "AllowDemoPathAccessOnly",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team/demo/*"
    },
    {
      "Sid": "AllowKmsForEbsAndS3",
      "Effect": "Allow",
      "Action": [
        "kms:Decrypt",
        "kms:DescribeKey",
        "kms:GenerateDataKey*"
      ],
      "Resource": "arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9"
    }
  ]
}
```

#### **A.2 securex-ir-containment-policy as first created (11:48:47Z): includes the removed Authorize/Revoke statement** 

```
{
```

Page 12 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

```
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowEC2ReadAndContainmentActions",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribeSecurityGroups",
        "ec2:ModifyNetworkInterfaceAttribute",
        "ec2:DisassociateIamInstanceProfile"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AllowQuarantineSecurityGroupAttachmentOnly",
      "Effect": "Allow",
      "Action": [
        "ec2:AuthorizeSecurityGroupEgress",
        "ec2:AuthorizeSecurityGroupIngress",
        "ec2:RevokeSecurityGroupEgress",
        "ec2:RevokeSecurityGroupIngress"
      ],
      "Resource": "arn:aws:ec2:us-east-1:471565333548:security-group/sg-00b87fbe2fbe9501c"
    },
    {
      "Sid": "AllowEmergencyDenyOnWorkloadRoleOnly",
      "Effect": "Allow",
      "Action": [
        "iam:PutRolePolicy"
      ],
      "Resource": "arn:aws:iam::471565333548:role/securex-ec2-lab-role"
    },
    {
      "Sid": "AllowPublishAlertsToSNS",
      "Effect": "Allow",
      "Action": [
        "sns:Publish"
      ],
      "Resource": "arn:aws:sns:us-east-1:471565333548:securex-security-alerts"
    }
  ]
}
```

#### **A.3 securex-ir-containment-policy after the P2 review (14:26:06Z): the 3-statement version, before the two read statements were added at 16:40:31Z** 

```
{
```

```
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowEC2ReadAndContainmentActions",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribeSecurityGroups",
        "ec2:ModifyNetworkInterfaceAttribute",
        "ec2:DisassociateIamInstanceProfile"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AllowEmergencyDenyOnWorkloadRoleOnly",
      "Effect": "Allow",
      "Action": [
        "iam:PutRolePolicy"
      ],
      "Resource": "arn:aws:iam::471565333548:role/securex-ec2-lab-role"
    },
    {
      "Sid": "AllowPublishAlertsToSNS",
      "Effect": "Allow",
      "Action": [
        "sns:Publish"
      ],
      "Resource": "arn:aws:sns:us-east-1:471565333548:securex-security-alerts"
    }
```

Page 13 of 14 

SecureX Stage P2 Handoff Record v03.1 (IAM & KMS) 

```
  ]
```

```
}
```

Page 14 of 14 

## **Errata added after P4 (2026-11-16)** 

The P2 record before this page is unchanged. It stays a closed historical record, as it did when P3 finished; current project state lives in the Consolidated Handoff v05. Added by P4 (Ghada AboElfadl). Times are UTC. Labels: CONFIRMED (seen in Console), USER-CONFIRMED (stated by owner), PLANNED, DEFERRED, UNKNOWN, FAILED, NOT RUN. 

|**Where**|**Earlier text**|**Correction (CONFIRMED in the Console)**|
|---|---|---|
|Section 12 (preserved P1 record), securex-vpc|vpc-07c8cce4eb4fe9fcc|vpc-07c8cce40b4f09fcc (copied from the Console by P4).<br>Use this value.|
|Section 8 deferred work: Macie statement in key<br>policy|Owner P3|DONE by P3. The key policy now has 5 statements (v04<br>Section 6).|
|Section 8: SSE-KMS on all 3 buckets|Owner P3|DONE by P3.|
|Section 6 / 8: functional tests marked NOT RUN<br>(Session Manager, S3 demo/ read/write, listing<br>outside demo/ denied, SSE-KMS put, encrypted<br>EBS, end-to-end connectivity)|Needs EC2 (P4)|DONE by P4, all PASSED (v05 Section 4).|
|Section 8: interface endpoints (ssm,<br>ssmmessages)|Create only when<br>needed, then delete|Created by P4 on 2026-11-16 and NOT deleted (team<br>decision). Keep-or-delete decision OPEN (v05 Section 9).|
|Section 8: narrow ModifyNetworkInterfaceAttribute<br>and DisassociateIamInstanceProfile|IDs not yet available|IDs now available (v05 Section 7). P6 edits the policy.|
|Section 8: SNS topic, log groups, trail SSE-KMS<br>and SourceArn|Owner P5|Still OPEN (P5).|
|Acceptance fields (Next owner accepted; Handoff<br>reviewed)|Blank|Ignore them (team decision).|



No P2 resource (key, key policy, roles, inline policies, instance profile) was changed in P4. 

P2 handoff v03.1: errata after P4 

Page 1 



## **Errata added after P5 (2026-11-21)** 

The P2 record and the "Errata added after P4" page above are unchanged. The P2 record stays a closed historical record; current project state lives in the Consolidated Handoff v06. Added by P5 (Youssef, IAM user Youssef-Salem). Times are UTC unless marked EET. Labels: CONFIRMED (seen in Console), USER-CONFIRMED (stated by owner), PLANNED, DEFERRED, UNKNOWN, FAILED, NOT RUN. 

|**Where**|**Earlier text**|**Correction / update**|
|---|---|---|
|Section 4 / key policy, statement AllowCloudTrailEncryptLogs|Condition ArnLike aws:SourceArn = arn:aws:cloudtrail:us-east-1:471565333548:trail/\*|CHANGED by P5 to the real trail ARN arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail (key policy JSON pasted by P5, USER-CONFIRMED). The StringLike condition on kms:EncryptionContext:aws:cloudtrail:arn is UNCHANGED (arn:aws:cloudtrail:\*:471565333548:trail/\*). The other 4 statements are unchanged. The policy still has 5 statements.|
|Section 8 deferred work: SNS topic, log groups, trail SSE-KMS and SourceArn|Owner P5|DONE by P5: topic arn:aws:sns:us-east-1:471565333548:securex-security-alerts exists (it is the ARN already referenced by securex-ir-containment-policy); log groups /aws/securex/vpc-flowlogs and /aws/securex/cloudtrail exist; trail securex-audit-trail delivers with SSE-KMS (v06 Section 4).|
|Section 8: CloudTrail and VPC Flow Log role use|Roles not yet used|securex-vpc-flowlogs-role is used by Flow Log fl-08004b79784c17f86 (delivery CONFIRMED). securex-audit-cloudtrail-role is used by the trail for CloudWatch Logs (delivery CONFIRMED). Neither role was changed and neither was broadened.|
|Section 4.2 securex-ir-containment-policy, AllowPublishAlertsToSNS|Topic did not exist|The topic now exists with the same ARN. The policy was NOT changed by P5. Narrowing of the other statements is still open (P6).|
|Section 12 (preserved P1 record) and earlier errata|VPC ID vpc-07c8cce40b4f09fcc|Confirmed again by P5 against the Flow Log (vpc-07c8cce40b4f09fcc, Console).|

No P2 role, inline policy, instance profile or the key itself was changed in P5. The only P2 change is the key-policy condition above. 

P2 handoff v03.1: errata after P5 

Page 1
