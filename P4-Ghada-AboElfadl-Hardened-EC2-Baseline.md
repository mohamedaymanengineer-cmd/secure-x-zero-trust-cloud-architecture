# Secure-X Stage P4 Handoff — Hardened Private EC2 Compute Baseline

| Field | Value |
|-------|-------|
| **Project** | Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 Team) |
| **Stage** | P4 — Hardened Private EC2 Compute Baseline & PrivateLink SSM/S3 Validation |
| **Owner** | Ghada AboElfadl (IAM Username: `Ghada-AboElfadl`) |
| **AWS Account / Region** | `471565333548` / `us-east-1` |
| **Mandatory Tags** | `Project=SecureX`, `Environment=Project`, `Owner=P4`, `ManagedBy=Console` (+ `AutoContain=true`) |
| **Inputs from P1, P2 & P3** | Private Subnet `subnet-02c5eb0d5e99f95d3` (`us-east-1a`), Workload SG `sg-0ebe6569562c0ec93`, Endpoints SG `sg-0af5506348f7b03e2`, Instance Profile `securex-ec2-lab-role`, KMS Key `2a0d76fd-b87f-4cac-81e2-7c273436d6c9`, Bucket `securex-data-471565333548-top1team` |
| **Handed Off To** | **Stage P6 (Rana Abdelsalam)** — Hardened compute baseline and validated SSM/S3 connectivity used as the foundation for application deployment (`securex_web.py`), Golden AMI baking, Launch Template, Multi-AZ Auto Scaling, and automated threat containment |
| **Status** | **COMPLETED — VERIFIED IN CONSOLE & SSM** |

---

## 1. Stage Scope & Architecture Role
Stage P4 establishes and validates the **hardened, zero-trust EC2 compute baseline** (`securex-app-01`) inside the isolated private VPC built in Stage P1:
1. **Zero Public Exposure:** Provisioned strictly inside `securex-app-private-a` (`10.60.10.0/24`) with auto-assign public IPv4 disabled and bound to `sg-0ebe6569562c0ec93` (`securex-workload-sg`).
2. **Host, Metadata & Storage Hardening:** Enforced IMDSv2 (`HttpTokens: required`) to block SSRF credential theft, encrypted the root EBS volume at creation with Customer Managed KMS Key `alias/securex-data-key`, and attached `securex-ec2-lab-role` (zero static IAM access keys or `.pem` SSH key pairs).
3. **Zero-Bastion Management & Private Data-Plane Validation:** Proved that an isolated private EC2 instance with zero internet routing can register with AWS Systems Manager over PrivateLink (`vpce-0d72bd76097f7176b` / `vpce-0ffa942b38f9dac6d`) and perform KMS-encrypted S3 operations over the S3 Gateway VPC Endpoint (`vpce-02d057aac2583f6a4`).

---

## 2. Architectural Design Rationale (Why Ghada Built It This Way)
- **IMDSv2 Session-Token Enforcement (`HttpTokens: required`):** Legacy IMDSv1 allows any local process or Server-Side Request Forgery (SSRF) payload to query `http://169.254.169.254/latest/meta-data/iam/security-credentials/` via a simple `GET` request. Requiring IMDSv2 forces a `PUT` request with `X-aws-ec2-metadata-token-ttl-seconds` first, neutralizing SSRF credential harvesting.
- **KMS-Encrypted Root Volume at Launch (`alias/securex-data-key`):** Encrypting the root EBS volume with `2a0d76fd-b87f-4cac-81e2-7c273436d6c9` protects OS logs, temporary runtime files, and credentials at rest, while guaranteeing that any forensic EBS snapshot created during incident containment inherits Customer Managed KMS encryption automatically.
- **Elimination of SSH (`TCP 22`) & Bastion Hosts:** Opening port `22` or managing `.pem` private keys introduces brute-force and credential-leakage risks. Using AWS SSM Session Manager provides IAM-authenticated, CloudTrail-audited shell access with zero open inbound network ports on `sg-0ebe6569562c0ec93`.
- **ABAC Containment Readiness (`AutoContain=true`):** Tagging the workload instance with `Project=SecureX`, `Environment=Project`, and `AutoContain=true` aligns the compute layer with the IAM Attribute-Based Access Control conditions defined in Stage P2 (`securex-ir-containment-policy`), enabling automated quarantine in Stage P6 without risking accidental isolation of non-target resources.

---

## 3. Private Control-Plane & Data-Plane Connectivity Flow
Even though `securex-app-01` has **no Internet Gateway, no NAT Gateway, and no Public IPv4**, Ghada validated two private AWS communication channels from inside the instance:
- **Management Control Plane (SSM Session Manager):**
  - The pre-installed Amazon SSM Agent initiates outbound `HTTPS (TCP 443)` sessions from `sg-0ebe6569562c0ec93` to `sg-0af5506348f7b03e2` (`securex-endpoints-sg`).
  - Private DNS resolves `ssm.us-east-1.amazonaws.com` and `ssmmessages.us-east-1.amazonaws.com` to the private ENIs of `vpce-0d72bd76097f7176b` and `vpce-0ffa942b38f9dac6d` inside `subnet-02c5eb0d5e99f95d3`.
- **Storage Data Plane (Amazon S3 + KMS):**
  - Outbound `HTTPS (TCP 443)` traffic destined for S3 matches managed prefix list `pl-63a5400a` in `rtb-0e7d52f3d6dbbaf80` (`securex-app-rt`) and routes privately through `vpce-02d057aac2583f6a4` (`securex-s3-gateway-vpce`).
  - Both the VPC Endpoint Policy (Stage P1) and `securex-ec2-workload-policy` (Stage P2) evaluate the request, permitting reads from `securex-data-471565333548-top1team` and KMS-encrypted writes strictly under `demo/*`.

---

## 4. Host Hardening & Attack Surface Reduction Matrix
| Attack Vector / Risk | Legacy / Default Weak Config | Ghada's Hardened Baseline Control | Security Impact |
|----------------------|------------------------------|-----------------------------------|-----------------|
| **Inbound Network Scanning / Brute Force** | Public IPv4 + SSH `TCP 22` open | Public IPv4 **Disabled** + **0 inbound SSH rules**; access via SSM PrivateLink | Eliminates external network exposure completely |
| **SSRF Metadata Credential Theft** | IMDSv1 enabled (`HttpTokens: optional`) | **IMDSv2 Enforced** (`HttpTokens: required`, Hop Limit `1`) | Blocks unauthenticated metadata `GET` requests |
| **Unencrypted Disk / Snapshot Exposure** | Default unencrypted EBS volume | Root EBS encrypted with **CMK `alias/securex-data-key`** | Enforces data-at-rest cryptography & encrypted forensics |
| **Static IAM Credential Leakage** | Long-lived `AWS_ACCESS_KEY_ID` on disk | Short-lived credentials via **`securex-ec2-lab-role`** Instance Profile | Automatic credential rotation & zero hardcoded secrets |
| **Unauthorized Data Exfiltration / Deletion** | Broad `s3:*` permissions | Scoped read + `PutObject` only on `demo/*`; `DeleteObject` omitted | Prevents bucket tampering or unauthorized uploads |
| **Uncontrolled Quarantine Blast Radius** | Untagged EC2 resources | Mandatory tags + **`AutoContain=true`** | Enables deterministic ABAC incident isolation |
---

## 5. Step-by-Step Execution Summary (What Ghada Configured)
1. Provisioned baseline EC2 instance `securex-app-01` (`t3.micro`, Amazon Linux) inside `subnet-02c5eb0d5e99f95d3` (`securex-app-private-a`, `us-east-1a`) with auto-assign public IPv4 explicitly disabled.
2. Attached Security Group `sg-0ebe6569562c0ec93` (`securex-workload-sg`) and IAM Instance Profile `securex-ec2-lab-role`.
3. Configured root EBS volume (`8 GB gp3`) encryption at launch using `arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9` (`alias/securex-data-key`).
4. Enforced **IMDSv2 (`Metadata version: V2 only (token required)`)** in Advanced Instance Details and omitted any `.pem` SSH key pair (`Proceed without a key pair`).
5. Applied mandatory governance and containment tags (`Project=SecureX`, `Environment=Project`, `Owner=P4`, `ManagedBy=Console`, `AutoContain=true`).
6. Connected into `securex-app-01` via **AWS Systems Manager Session Manager** and executed end-to-end verification tests for IMDSv2, IAM role identity, and private S3 Gateway VPC Endpoint read/write policies.

---

## 6. Baseline Compute Configuration Inventory
| Parameter | Configured Value |
|-----------|------------------|
| **Baseline Instance Name** | `securex-app-01` (baseline reference instance; subsequently retired after Stage P6 migrated workloads to the Multi-AZ Auto Scaling fleet) |
| **Instance Type / OS** | `t3.micro` / Amazon Linux (SSM Agent pre-installed) |
| **VPC / Subnet** | `vpc-07c8cce40b4f09fcc` / `subnet-02c5eb0d5e99f95d3` (`securex-app-private-a`, `us-east-1a`) |
| **Public IPv4 / SSH Key Pair** | Public IPv4: `Disabled` (Private IPv4 only) / Key Pair: `None` (SSM-only access) |
| **Security Group** | `sg-0ebe6569562c0ec93` (`securex-workload-sg`) |
| **IAM Instance Profile** | `securex-ec2-lab-role` (`arn:aws:iam::471565333548:instance-profile/securex-ec2-lab-role`) |
| **Instance Metadata Service** | IMDSv2 Required (`HttpTokens: required`, `HttpEndpoint: enabled`) |
| **Root EBS Volume Encryption** | `8 GB gp3` — Encrypted with KMS Key `alias/securex-data-key` (`2a0d76fd-b87f-4cac-81e2-7c273436d6c9`) |
| **Applied Resource Tags** | `Project=SecureX`, `Environment=Project`, `Owner=P4`, `ManagedBy=Console`, `AutoContain=true` |

---

## 7. Verification Commands & Expected Outcomes (Executed via SSM)
The following validation checks were executed inside the private SSM session on `securex-app-01` to confirm zero-trust compliance before handing off to downstream stages:

```bash
# 1. Verify IMDSv1 is blocked (must return HTTP 401 Unauthorized)
curl -s -o /dev/null -w "%{http_code}\n" http://169.254.169.254/latest/meta-data/

# 2. Verify IMDSv2 token-authenticated metadata query succeeds (returns Instance ID)
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id

# 3. Verify IAM Instance Profile identity
aws sts get-caller-identity --region us-east-1

# 4. Verify private S3 read access via S3 Gateway VPCE (must succeed)
aws s3 ls s3://securex-data-471565333548-top1team/ --region us-east-1

# 5. Verify scoped KMS-encrypted write to demo/* (must succeed)
echo "SecureX P4 PrivateLink Verification" > /tmp/securex-test.txt
aws s3 cp /tmp/securex-test.txt s3://securex-data-471565333548-top1team/demo/securex-test.txt \
  --sse aws:kms --sse-kms-key-id 2a0d76fd-b87f-4cac-81e2-7c273436d6c9 --region us-east-1

# 6. Verify write outside demo/* is blocked by IAM & VPCE policies (must fail with AccessDenied)
aws s3 cp /tmp/securex-test.txt s3://securex-data-471565333548-top1team/unauthorized.txt \
  --sse aws:kms --sse-kms-key-id 2a0d76fd-b87f-4cac-81e2-7c273436d6c9 --region us-east-1
```

- **Observed Results:**
  - IMDSv1 returned `401`; IMDSv2 returned the valid `i-...` Instance ID (**PASSED**).
  - `aws sts get-caller-identity` confirmed assumed role `arn:aws:sts::471565333548:assumed-role/securex-ec2-lab-role/...` (**PASSED**).
  - Listing `securex-data-471565333548-top1team` and uploading `demo/securex-test.txt` (`89 Bytes`, `SSE-KMS`) succeeded, while uploading `unauthorized.txt` at bucket root returned `AccessDenied` (**PASSED**).
- **Cost Note:** A single `t3.micro` instance incurs ~$0.0104/hr (~$0.40/month for `8 GB gp3` EBS). `securex-app-01` was cleanly retired once Stage P6 transitioned workloads to the Multi-AZ Auto Scaling fleet so no idle standalone compute costs remain.

---

## 8. CloudFormation YAML Baseline Mapping (Stage P4 Compute Standards)
| Baseline Setting | CloudFormation Property Representation | Value Enforced |
|------------------|----------------------------------------|----------------|
| **Private Subnet Placement** | `SubnetId` / `NetworkInterfaces.SubnetId` | `!Ref AppPrivateSubnetA` (`10.60.10.0/24`) |
| **No Public IPv4** | `AssociatePublicIpAddress` | `false` |
| **Workload Security Group** | `SecurityGroupIds` / `Groups` | `[!Ref WorkloadSecurityGroup]` (`sg-0ebe6569562c0ec93`) |
| **IAM Instance Profile** | `IamInstanceProfile` | `!Ref EC2WorkloadInstanceProfile` (`securex-ec2-lab-role`) |
| **IMDSv2 Enforcement** | `MetadataOptions.HttpTokens` | `required` |
| **Encrypted EBS Root Volume** | `BlockDeviceMappings.Ebs.Encrypted` & `KmsKeyId` | `true` / `!GetAtt SecureXDataKey.Arn` |
| **ABAC & Governance Tags** | `Tags` / `TagSpecifications` | `Project=SecureX`, `Environment=Project`, `Owner=P4`, `AutoContain=true` |