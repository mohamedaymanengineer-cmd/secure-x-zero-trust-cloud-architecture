# Secure-X Stage P3 Handoff — S3 Storage, Object Lock (WORM) & Amazon Macie

| Field | Value |
|-------|-------|
| **Project** | Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 Team) |
| **Stage** | P3 — S3 Data Protection, WORM Immutability, Encryption Enforcement & Macie PII Discovery |
| **Owner** | Donia Elmasry (IAM Username: `Donia-Elmasry`) |
| **AWS Account / Region** | `471565333548` / `us-east-1` |
| **Mandatory Tags** | `Project=SecureX`, `Environment=Project`, `Owner=P3`, `ManagedBy=Console` |
| **Inputs from P1 & P2** | S3 Gateway VPCE `vpce-02d057aac2583f6a4`, KMS Key `alias/securex-data-key` (`2a0d76fd-b87f-4cac-81e2-7c273436d6c9`), EC2 Role `securex-ec2-lab-role` |
| **Status** | **COMPLETED — VERIFIED IN CONSOLE (COMPLIANCE MODE + LEGAL HOLD ACTIVE)** |

---

## 1. Stage Scope & Architecture Role
Stage P3 establishes the **immutable storage and data-classification layer** across three dedicated S3 buckets (`data`, `evidence`, and `audit`) integrated with **Amazon Macie**:
1. **Strict Segregation of Duties:** Separates application/demo objects (`data`), forensic incident artifacts (`evidence`), and CloudTrail audit logs (`audit`) into isolated buckets with tailored bucket policies.
2. **Defense-in-Depth Encryption & Transport Security:** Enforces HTTPS (`aws:SecureTransport`) and Customer Managed KMS encryption (`SSE-KMS`) at the bucket-policy level so unencrypted or non-KMS uploads are rejected automatically.
3. **Tamper-Proof WORM Immutability:** Protects all three buckets with **S3 Object Lock in Compliance Mode (2-day default retention)**—preventing even the AWS Root user from deleting or altering object versions during the retention window—combined with **Object Lock Legal Hold (`Enabled`)** on forensic evidence (`forensic-evidence-test.txt`) to freeze investigation artifacts indefinitely until explicitly cleared.
4. **Automated Sensitive Data Discovery:** Uses **Amazon Macie** to scan KMS-encrypted S3 objects and detect Personally Identifiable Information (PII).

---

## 2. Architectural Design Rationale (Why Donia Built It This Way)
- **Upgrade from Governance to Compliance Mode (2 Days):** Governance Mode allows privileged IAM principals with `s3:BypassGovernanceRetention` to override retention locks. Switching all three buckets to **Compliance Mode (2 days)** guarantees strict WORM immutability against credential compromise or insider tampering while keeping post-demo teardown manageable after 48 hours.
- **Forensic Legal Hold on Evidence (`forensic-evidence-test.txt`):** In real-world incident response, investigations often outlast fixed retention periods. Enabling **Object Lock Legal Hold** on `forensic-evidence-test.txt` inside `securex-evidence-471565333548-top1team` ensures the artifact remains locked even after its initial retention period expires, until an authorized investigator disables the hold.
- **Dual-Layer Prefix Scoping (`demo/*`):** Write permissions to `securex-data-471565333548-top1team` are restricted to `demo/*` across both the EC2 IAM policy (P2) and the S3 Gateway VPC Endpoint policy (P1), while bucket-wide reads remain enabled so the web application can fetch root UI assets (`securex-banner.png`).
- **KMS Bucket Keys Enabled:** Enabling S3 Bucket Keys across all three buckets reduces KMS `GenerateDataKey` / `Decrypt` API call volume and cost while maintaining full `SSE-KMS` protection.

---

## 3. Step-by-Step Execution Summary (What Donia Configured)
1. Created three versioned S3 buckets with **Object Lock enabled at creation** and **Block All Public Access** turned ON across all four settings.
2. Configured default server-side encryption on all three buckets to **SSE-KMS** using `arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9` with **Bucket Key enabled**.
3. Configured **Object Lock Default Retention** on all three buckets to **Compliance Mode — 2 Days (Fixed retention)**, and verified `Object Lock legal hold: Enabled` on `forensic-evidence-test.txt`.
4. Applied least-privilege JSON Bucket Policies enforcing TLS (`aws:SecureTransport`), KMS encryption headers, and CloudTrail log delivery permissions.
5. Uploaded and verified clean objects (`securex-banner.png`, `macie-sample-pii.txt`, `demo/securex-test.txt`, `demo/p4-write-test.txt`, and `forensic-evidence-test.txt`).
6. Enabled **Amazon Macie** in `us-east-1` and ran a sensitive data discovery job on `securex-data-471565333548-top1team` to detect PII in `macie-sample-pii.txt`.

---

## 4. Active Resources Inventory

### 4.1 S3 Buckets & Security Posture
| Bucket Name | Purpose | Encryption | Public Access | Object Lock Configuration | Key Objects Verified |
|-------------|---------|------------|---------------|---------------------------|----------------------|
| `securex-data-471565333548-top1team` | App UI assets, Macie PII sample & scoped `demo/*` writes | `SSE-KMS` (`alias/securex-data-key`) + Bucket Key | Blocked (All 4 ON) | **Enabled** — Default: **Compliance (2 Days)** | `securex-banner.png` (339.2 KB), `macie-sample-pii.txt` (73 B), `demo/securex-test.txt` (89 B), `demo/p4-write-test.txt` (32 B) |
| `securex-evidence-471565333548-top1team` | Forensic evidence & containment artifacts | `SSE-KMS` (`alias/securex-data-key`) + Bucket Key | Blocked (All 4 ON) | **Enabled** — Default: **Compliance (2 Days)** + **Legal Hold (`Enabled`)** on evidence file | `forensic-evidence-test.txt` (`Legal hold: Enabled`) |
| `securex-audit-471565333548-top1team` | Immutable CloudTrail audit & S3 data event logs | `SSE-KMS` (`alias/securex-data-key`) + Bucket Key | Blocked (All 4 ON) | **Enabled** — Default: **Compliance (2 Days)** | `AWSLogs/471565333548/CloudTrail/...` |

### 4.2 Amazon Macie Configuration
| Component | Configuration / Value |
|-----------|-----------------------|
| **Service Status** | Enabled in `us-east-1` (Service-linked role `AWSServiceRoleForAmazonMacie` authorized in KMS Key Policy) |
| **Target Bucket Scanned** | `securex-data-471565333548-top1team` |
| **Sample PII Test Object** | `s3://securex-data-471565333548-top1team/macie-sample-pii.txt` (73 Bytes, `SSE-KMS`) |
| **Verification Outcome** | Macie successfully decrypted the KMS-protected object and generated PII sensitivity findings |
---

## 5. Exact Bucket Policy JSON Definitions

### 5.1 Data & Evidence Bucket Policies (`securex-data-471565333548-top1team` & `securex-evidence-471565333548-top1team`)
Enforces HTTPS-only access (`aws:SecureTransport`) and rejects any upload that does not use `aws:kms` encryption with `alias/securex-data-key` *(replace `<BUCKET_NAME>` with `securex-data-471565333548-top1team` or `securex-evidence-471565333548-top1team`)*:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyInsecureTransport",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:*",
      "Resource": [
        "arn:aws:s3:::<BUCKET_NAME>",
        "arn:aws:s3:::<BUCKET_NAME>/*"
      ],
      "Condition": {
        "Bool": {
          "aws:SecureTransport": "false"
        }
      }
    },
    {
      "Sid": "DenyUnencryptedObjectUploads",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::<BUCKET_NAME>/*",
      "Condition": {
        "StringNotEquals": {
          "s3:x-amz-server-side-encryption": "aws:kms"
        }
      }
    },
    {
      "Sid": "DenyWrongKMSKeyUploads",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::<BUCKET_NAME>/*",
      "Condition": {
        "StringNotEquals": {
          "s3:x-amz-server-side-encryption-aws-kms-key-id": "arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9"
        }
      }
    }
  ]
}
```

### 5.2 Audit Bucket Policy (`securex-audit-471565333548-top1team`)
Enforces TLS and grants `cloudtrail.amazonaws.com` scoped delivery permissions for `securex-audit-trail`:

```json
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
      "Condition": {
        "Bool": {
          "aws:SecureTransport": "false"
        }
      }
    },
    {
      "Sid": "AWSCloudTrailAclCheck",
      "Effect": "Allow",
      "Principal": {
        "Service": "cloudtrail.amazonaws.com"
      },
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
      "Principal": {
        "Service": "cloudtrail.amazonaws.com"
      },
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

---

## 6. Verification, Teardown Notes & Cost
- **Validation Tests:**
  - Unencrypted or HTTP `PutObject` requests rejected with `403 AccessDenied` (**PASSED**).
  - Permanent deletion of `securex-banner.png` version blocked by S3 Object Lock **Compliance Mode** (**PASSED**).
  - Legal Hold verified `Enabled` on `forensic-evidence-test.txt` in `securex-evidence-471565333548-top1team` (**PASSED**).
  - Amazon Macie PII classification completed on `macie-sample-pii.txt` (**PASSED**).
- **Post-Defense Teardown Requirement:** Because all three buckets use **Compliance Mode (2 days)**, object versions cannot be permanently deleted until 48 hours after upload, and `Object Lock legal hold` on `forensic-evidence-test.txt` must first be toggled to `Disabled` before emptying the evidence bucket.
- **Cost:** S3 Standard storage for <1 MB of objects costs **<$0.01/month**; Amazon Macie 30-day free trial covers initial discovery scans.

---

## 7. CloudFormation YAML Resource Mapping (For IaC Generation)
| Logical ID | CloudFormation Resource Type | Key Properties / Dependencies |
|------------|------------------------------|-------------------------------|
| `DataBucket` | `AWS::S3::Bucket` | `BucketName: securex-data-471565333548-top1team`, `ObjectLockEnabled: true`, `ObjectLockConfiguration` (`Mode: COMPLIANCE`, `Days: 2`), `BucketEncryption` (`aws:kms` + `BucketKeyEnabled: true`), `PublicAccessBlockConfiguration` (all `true`) |
| `EvidenceBucket` | `AWS::S3::Bucket` | `BucketName: securex-evidence-471565333548-top1team`, `ObjectLockEnabled: true`, `ObjectLockConfiguration` (`Mode: COMPLIANCE`, `Days: 2`), `BucketEncryption` (`aws:kms`), `PublicAccessBlockConfiguration` (all `true`) |
| `AuditBucket` | `AWS::S3::Bucket` | `BucketName: securex-audit-471565333548-top1team`, `ObjectLockEnabled: true`, `ObjectLockConfiguration` (`Mode: COMPLIANCE`, `Days: 2`), `BucketEncryption` (`aws:kms`), `PublicAccessBlockConfiguration` (all `true`) |
| `DataBucketPolicy` / `EvidenceBucketPolicy` / `AuditBucketPolicy` | `AWS::S3::BucketPolicy` | Enforces `aws:SecureTransport`, `SSE-KMS` key ID, and `cloudtrail.amazonaws.com` `aws:SourceArn` |