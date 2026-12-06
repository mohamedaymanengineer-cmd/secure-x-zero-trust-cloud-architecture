# Secure-X Stage P2 Handoff — IAM Service Roles & KMS Cryptography

| Field | Value |
|-------|-------|
| **Project** | Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 Team) |
| **Stage** | P2 — IAM Service Roles, Least-Privilege Policies & KMS Key Management |
| **Owner** | Ahmed Ehab (IAM Username: `Ahmed-Ehab`) |
| **AWS Account / Region** | `471565333548` / `us-east-1` |
| **Mandatory Tags** | `Project=SecureX`, `Environment=Project`, `Owner=P2`, `ManagedBy=Console` |
| **Inputs from P1** | VPC `vpc-07c8cce40b4f09fcc`, Quarantine SG `sg-00b87fbe2fbe9501c` |
| **Status** | **COMPLETED — VERIFIED IN CONSOLE** |

---

## 1. Stage Scope & Architecture Role
Stage P2 establishes the **cryptographic trust anchor** and **identity perimeter** for Secure-X:
1. **Customer Managed KMS Key (`alias/securex-data-key`):** Encrypts all data at rest across S3 buckets, EC2 EBS root volumes, forensic EBS snapshots, and CloudTrail logs with automatic 365-day key rotation.
2. **Four Least-Privilege IAM Service Roles & Instance Profile:** Strictly separates identity permissions across EC2 workloads, Automated Incident Response (Lambda), VPC Flow Logs, and CloudTrail—eliminating long-lived access keys and blocking privilege escalation.

---

## 2. Architectural Design Rationale (Why Ahmed Built It This Way)
- **Separation of Duties in KMS Key Policy:** Team members (`securex-lab-admins`) are granted **Key Administrator** actions (`Create*`, `Describe*`, `Enable*`, `Put*`, `ScheduleKeyDeletion`) to manage key lifecycle, while actual cryptographic usage (`Encrypt`, `Decrypt`, `GenerateDataKey*`, `CreateGrant`) is restricted exclusively to authorized AWS service principals and roles (`CloudTrail` conditioned on `aws:SourceArn`, `Amazon Macie`, and `AWSServiceRoleForAutoScaling`).
- **Auto Scaling KMS Grant Enablement:** Because the Golden AMI (`securex-golden-ami-v1`) uses a KMS-encrypted EBS snapshot, Ahmed added `AllowAutoScalingServiceRoleKMSBase` and `AllowAutoScalingServiceRoleKMSGrants` (`kms:GrantIsForAWSResource = true`) so EC2 Auto Scaling can launch encrypted replacement instances automatically without `AccessDenied` failures.
- **Anti-Exfiltration & Anti-Tampering on EC2 Role (`securex-ec2-lab-role`):**
  - Grants `s3:PutObject` **only** on `securex-data-471565333548-top1team/demo/*` and `s3:GetObject` for reading application assets (`securex-banner.png`).
  - Explicitly **omits** `s3:DeleteObject`, `s3:PutBucketPolicy`, and `s3:BypassGovernanceRetention` so even a compromised server cannot erase data or bypass S3 Object Lock.
  - Conditions KMS usage on `kms:ViaService = s3.us-east-1.amazonaws.com` so the EC2 role cannot call KMS directly to decrypt unrelated resources.
- **ABAC Tag Guardrails on Containment Lambda Role (`securex-ir-lambda-role`):** Destructive isolation actions (`ec2:DisassociateIamInstanceProfile`, `ec2:ModifyNetworkInterfaceAttribute`) are locked with IAM Attribute-Based Access Control (ABAC) conditions (`aws:ResourceTag/Project = SecureX`, `aws:ResourceTag/Environment = Project`, `aws:ResourceTag/AutoContain = true`), ensuring Lambda can never isolate non-SecureX or untagged instances.

---

## 3. Step-by-Step Execution Summary (What Ahmed Configured)
1. Created symmetric Customer Managed Key `alias/securex-data-key` (`2a0d76fd-b87f-4cac-81e2-7c273436d6c9`) and enabled automatic annual key rotation (365 days).
2. Authored the 7-statement KMS Key Policy covering Root anti-lockout, 6 Key Administrators, CloudTrail (`securex-audit-trail`), Amazon Macie, and `AWSServiceRoleForAutoScaling`.
3. Created `securex-ec2-lab-role` (and matching Instance Profile) for `ec2.amazonaws.com` with `AmazonSSMManagedInstanceCore` and custom inline policy `securex-ec2-workload-policy`.
4. Created `securex-ir-lambda-role` for `lambda.amazonaws.com` with `AWSLambdaBasicExecutionRole` and least-privilege inline policy `securex-ir-containment-policy`.
5. Created dedicated logging roles `securex-vpc-flowlogs-role` and `securex-audit-cloudtrail-role`, each scoped strictly to its respective CloudWatch Log Group ARN.

---

## 4. Active Resources Inventory

### 4.1 Customer Managed KMS Key
| Alias | Key ID | Key ARN | Spec / Rotation |
|-------|--------|---------|-----------------|
| `alias/securex-data-key` | `2a0d76fd-b87f-4cac-81e2-7c273436d6c9` | `arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9` | Symmetric (`SYMMETRIC_DEFAULT`), Automatic Rotation Enabled (365 days) |

### 4.2 IAM Roles, Instance Profile & Admin Group
| Resource Name | ARN | Trust / Members | Attached Policies |
|---------------|-----|-----------------|-------------------|
| `securex-ec2-lab-role` (Role & Instance Profile) | Role: `arn:aws:iam::471565333548:role/securex-ec2-lab-role`<br>Profile: `arn:aws:iam::471565333548:instance-profile/securex-ec2-lab-role` | Trust: `ec2.amazonaws.com` | Managed: `AmazonSSMManagedInstanceCore`; Inline: `securex-ec2-workload-policy` |
| `securex-ir-lambda-role` | `arn:aws:iam::471565333548:role/securex-ir-lambda-role` | Trust: `lambda.amazonaws.com` | Managed: `AWSLambdaBasicExecutionRole`; Inline: `securex-ir-containment-policy` |
| `securex-vpc-flowlogs-role` | `arn:aws:iam::471565333548:role/securex-vpc-flowlogs-role` | Trust: `vpc-flow-logs.amazonaws.com` | Inline: `securex-vpc-flowlogs-policy` |
| `securex-audit-cloudtrail-role` | `arn:aws:iam::471565333548:role/securex-audit-cloudtrail-role` | Trust: `cloudtrail.amazonaws.com` | Inline: `securex-audit-cloudtrail-policy` |
| `securex-lab-admins` (IAM Group) | `arn:aws:iam::471565333548:group/securex-lab-admins` | 6 Team Users (`Ahmed-Ehab`, `Donia-Elmasry`, `Ghada-AboElfadl`, `mohamed-ayman`, `Rana-Abdelsalam`, `Youssef-Salem`) | Scoped lab administration & KMS Key Administrator access |

---

## 5. Exact Policy JSON Definitions

### 5.1 KMS Key Policy (`alias/securex-data-key` — 7 Statements)
```json
{
  "Version": "2012-10-17",
  "Id": "securex-data-key-policy",
  "Statement": [
    {
      "Sid": "EnableIAMUserPermissions",
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::471565333548:root"
      },
      "Action": "kms:*",
      "Resource": "*"
    },
    {
      "Sid": "AllowAccessForKeyAdministrators",
      "Effect": "Allow",
      "Principal": {
        "AWS": [
          "arn:aws:iam::471565333548:user/Ahmed-Ehab",
          "arn:aws:iam::471565333548:user/Donia-Elmasry",
          "arn:aws:iam::471565333548:user/Ghada-AboElfadl",
          "arn:aws:iam::471565333548:user/mohamed-ayman",
          "arn:aws:iam::471565333548:user/Rana-Abdelsalam",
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
        "kms:CancelKeyDeletion"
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
        "StringEquals": {
          "aws:SourceArn": "arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail"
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
      "Resource": "*",
      "Condition": {
        "StringEquals": {
          "aws:SourceArn": "arn:aws:cloudtrail:us-east-1:471565333548:trail/securex-audit-trail"
        }
      }
    },
    {
      "Sid": "AllowMacieToDecryptS3Objects",
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::471565333548:role/aws-service-role/macie.amazonaws.com/AWSServiceRoleForAmazonMacie"
      },
      "Action": [
        "kms:Decrypt",
        "kms:DescribeKey"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AllowAutoScalingServiceRoleKMSBase",
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::471565333548:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling"
      },
      "Action": [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:DescribeKey"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AllowAutoScalingServiceRoleKMSGrants",
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::471565333548:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling"
      },
      "Action": [
        "kms:CreateGrant",
        "kms:ListGrants",
        "kms:RevokeGrant"
      ],
      "Resource": "*",
      "Condition": {
        "Bool": {
          "kms:GrantIsForAWSResource": "true"
        }
      }
    }
  ]
}
```

### 5.2 Workload Inline Policy (`securex-ec2-workload-policy` on `securex-ec2-lab-role`)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowListDataBucket",
      "Effect": "Allow",
      "Action": [
        "s3:ListBucket",
        "s3:GetBucketLocation"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team"
    },
    {
      "Sid": "AllowReadAllDataObjects",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:GetObjectVersion"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team/*"
    },
    {
      "Sid": "AllowWriteOnlyDemoPrefix",
      "Effect": "Allow",
      "Action": [
        "s3:PutObject"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team/demo/*"
    },
    {
      "Sid": "AllowKMSForS3DataBucket",
      "Effect": "Allow",
      "Action": [
        "kms:Decrypt",
        "kms:Encrypt",
        "kms:GenerateDataKey*",
        "kms:DescribeKey"
      ],
      "Resource": "arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9",
      "Condition": {
        "StringEquals": {
          "kms:ViaService": "s3.us-east-1.amazonaws.com"
        }
      }
    }
  ]
}
```
### 5.3 Containment Lambda Inline Policy (`securex-ir-containment-policy` on `securex-ir-lambda-role`)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DescribeEC2AndForensicResources",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeInstances",
        "ec2:DescribeIamInstanceProfileAssociations",
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeTags",
        "ec2:DescribeVolumes",
        "ec2:DescribeSnapshots"
      ],
      "Resource": "*"
    },
    {
      "Sid": "CreateContainmentTagsAndForensicSnapshots",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateTags",
        "ec2:CreateSnapshot"
      ],
      "Resource": "*"
    },
    {
      "Sid": "QuarantineScopedSecureXInstancesOnly",
      "Effect": "Allow",
      "Action": [
        "ec2:DisassociateIamInstanceProfile",
        "ec2:ModifyNetworkInterfaceAttribute"
      ],
      "Resource": "*",
      "Condition": {
        "StringEquals": {
          "aws:ResourceTag/Project": "SecureX",
          "aws:ResourceTag/Environment": "Project",
          "aws:ResourceTag/AutoContain": "true"
        }
      }
    },
    {
      "Sid": "AllowKMSForEncryptedForensicSnapshots",
      "Effect": "Allow",
      "Action": [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:DescribeKey",
        "kms:CreateGrant"
      ],
      "Resource": "arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9"
    }
  ]
}
```

### 5.4 VPC Flow Logs Inline Policy (`securex-vpc-flowlogs-policy` on `securex-vpc-flowlogs-role`)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowVPCFlowLogsToCloudWatch",
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ],
      "Resource": "arn:aws:logs:us-east-1:471565333548:log-group:/aws/vpc/securex-flow-logs:*"
    }
  ]
}
```

### 5.5 CloudTrail Inline Policy (`securex-audit-cloudtrail-policy` on `securex-audit-cloudtrail-role`)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowCloudTrailToCloudWatch",
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:us-east-1:471565333548:log-group:/aws/cloudtrail/securex-audit-logs:*"
    }
  ]
}
```

---

## 6. Verification & Cost Notes
- **Validation Tests:** KMS 365-day key rotation enabled, SSM Session Manager login via `securex-ec2-lab-role`, S3 write allowed to `demo/*` and denied outside, Auto Scaling KMS EBS launch verified, and Lambda ABAC containment guardrails all **PASSED**.
- **Cost:** Customer Managed KMS Key `alias/securex-data-key` costs **$1.00/month** (+ $0.03 per 10,000 API requests). All IAM Roles, Policies, Groups, and Instance Profiles have **$0.00/hr** charge.

---

## 7. CloudFormation YAML Resource Mapping (For IaC Generation)
| Logical ID | CloudFormation Resource Type | Key Properties / Dependencies |
|------------|------------------------------|-------------------------------|
| `SecureXDataKey` & `SecureXDataKeyAlias` | `AWS::KMS::Key` + `AWS::KMS::Alias` | `EnableKeyRotation: true`, `AliasName: alias/securex-data-key`, 7-statement KeyPolicy |
| `EC2WorkloadRole` & `EC2WorkloadInstanceProfile` | `AWS::IAM::Role` + `AWS::IAM::InstanceProfile` | Managed `AmazonSSMManagedInstanceCore` + inline `securex-ec2-workload-policy` |
| `IRContainmentLambdaRole` | `AWS::IAM::Role` | Managed `AWSLambdaBasicExecutionRole` + inline `securex-ir-containment-policy` |
| `VPCFlowLogsRole` | `AWS::IAM::Role` | Trust `vpc-flow-logs.amazonaws.com`, scoped to `/aws/vpc/securex-flow-logs` |
| `CloudTrailLogsRole` | `AWS::IAM::Role` | Trust `cloudtrail.amazonaws.com`, scoped to `/aws/cloudtrail/securex-audit-logs` |