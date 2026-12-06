<div align="center">

# 🛡️ Secure-X
### Zero-Trust Cloud Architecture & Automated Threat Containment on AWS

[![Demo](https://img.shields.io/badge/▶_Demo-Watch_Live_Walkthrough-0969DA?style=for-the-badge&logo=google-drive&logoColor=white)](https://drive.google.com/file/d/1db15qMXkVin7n9uZ0vAJldyZqchXHNsr/view?usp=drive_link)
[![AWS](https://img.shields.io/badge/Cloud-AWS_(us--east--1)-FF9900?style=for-the-badge&logo=amazon-aws&logoColor=white)](https://aws.amazon.com/)
[![IaC](https://img.shields.io/badge/IaC-CloudFormation-8C4FFF?style=for-the-badge&logo=amazon-aws&logoColor=white)](securex-full-stack.yaml)
[![Python](https://img.shields.io/badge/Containment-Python_3.12-3776AB?style=for-the-badge&logo=python&logoColor=white)](#automated-6-step-containment--circuit-breaker)
[![Containment](https://img.shields.io/badge/Isolation_Time-1.54s-2EA043?style=for-the-badge)](#validation--live-containment-results)

**A 100% private, multi-AZ AWS security architecture that eliminates internet exposure, enforces WORM forensic immutability, isolates compromised EC2 workloads in 1.54 seconds, and self-heals with zero downtime.**

[Architecture](#-architecture-overview) • [Security Stages](#-architecture-stages--technical-handoffs) • [Containment Engine](#-automated-6-step-containment--circuit-breaker) • [Quick Start](#-quick-start--deployment) • [Live Demo & Validation](#-validation--live-containment-results) • [Cost Analysis](#-finops--cost-analysis)

</div>

---

## 🏛️ Architecture Overview

**Secure-X** eliminates public attack surfaces by operating inside an isolated Multi-AZ VPC (`10.60.0.0/16`) with **zero Internet Gateways, zero NAT Gateways, and zero Public IPv4 addresses**. All AWS API calls, telemetry pipelines, and administrative sessions traverse private AWS backbone endpoints (S3 Gateway & PrivateLink Interface Endpoints).

![Secure-X Full Architecture](diagrams/00-full-architecture.png)

### Key Design Principles
* **Zero Internet Exposure:** Strict network micro-segmentation across 4 private subnets (`us-east-1a` & `us-east-1b`) using chained Security Groups (`securex-alb-sg` → `securex-workload-sg` → `securex-endpoints-sg`) and a zero-rule `securex-quarantine-sg` jail.
* **No Bastion / No SSH (`TCP 22`):** Zero-trust administrative access via **AWS Systems Manager (SSM) Port Forwarding** over PrivateLink.
* **Immutable Forensics (WORM):** S3 Object Lock in **Compliance Mode** + **Legal Hold** backed by Customer-Managed KMS encryption (`alias/securex-data-key`), preventing deletion even by the AWS root account.
* **Sub-2-Second Automated Containment:** Event-driven Lambda response triggered by GuardDuty severity thresholds (`≥ 7.0`) with a stateful SSM **Circuit Breaker** to prevent infinite replacement loops.

---

## 🧱 Architecture Stages & Technical Handoffs

The infrastructure is modularized into six engineering stages, each documented with architecture decisions, IAM/network policies, and verification steps in [`Final-Stage-Handoffs/`](Final-Stage-Handoffs/):

| Stage | Domain | Key AWS Services | Technical Handoff Document |
| :--- | :--- | :--- | :--- |
| **P1** | **Private Network & Micro-Segmentation** | VPC (`10.60.0.0/16`), Private Subnets, Chained SGs, Quarantine SG, VPC Endpoints | [`P1-Mohamed-Ayman-Network-and-Connectivity.md`](Final-Stage-Handoffs/P1-Mohamed-Ayman-Network-and-Connectivity.md) |
| **P2** | **Identity & Key Management** | Least-Privilege IAM Roles, ABAC Guardrails, Customer-Managed KMS Key (365-day rotation) | [`P2-Ahmed-Ehab-IAM-and-KMS.md`](Final-Stage-Handoffs/P2-Ahmed-Ehab-IAM-and-KMS.md) |
| **P3** | **Immutable Storage & PII Discovery** | S3 Object Lock (Compliance + Legal Hold), Bucket/Endpoint Policies, Amazon Macie | [`P3-Donia-Elmasry-S3-Data-Protection-and-Macie.md`](Final-Stage-Handoffs/P3-Donia-Elmasry-S3-Data-Protection-and-Macie.md) |
| **P4** | **Hardened Compute & Zero-Trust Access** | Golden AMI (`securex-golden-ami-v1`), IMDSv2 Enforcement, Encrypted EBS, SSM Port Forwarding | [`P4-Ghada-AboElfadl-Hardened-EC2-Baseline.md`](Final-Stage-Handoffs/P4-Ghada-AboElfadl-Hardened-EC2-Baseline.md) |
| **P5** | **Telemetry & Tiered Threat Detection** | Multi-Region CloudTrail, VPC Flow Logs, CloudWatch Logs/Alarms, GuardDuty, EventBridge, SNS | [`P5-Youssef-Salem-Detection-Logging-and-Alerting.md`](Final-Stage-Handoffs/P5-Youssef-Salem-Detection-Logging-and-Alerting.md) |
| **P6** | **Automated Containment & Self-Healing** | Python 3.12 Lambda, Internal ALB, Multi-AZ Auto Scaling, SSM Circuit Breaker | [`P6-Rana-Abdelsalam-Automated-Containment-and-MultiAZ-Orchestration.md`](Final-Stage-Handoffs/P6-Rana-Abdelsalam-Automated-Containment-and-MultiAZ-Orchestration.md) |

---

## ⚡ Automated 6-Step Containment & Circuit Breaker

When **Amazon GuardDuty** detects a high-severity threat (`severity ≥ 7.0`), **EventBridge** invokes `securex-ir-containment`. After passing fail-closed validation (verifying AWS Account, Region, `schemaVersion 2.0`, `AutoContain=true` tag, and expected IAM role), the function executes an atomic 6-step isolation pipeline while **Auto Scaling** launches a clean replacement from `securex-golden-ami-v1`:

![Containment Lambda Six Steps and Circuit Breaker](diagrams/04-6-containment.png)

### Execution Workflow
1. **ALB Target Deregistration:** Immediately drains the compromised instance from `securex-app-tg` (`elbv2:DeregisterTargets`) to stop routing traffic to it.
2. **ASG Detachment:** Detaches the instance from `securex-app-asg` (`ShouldDecrementDesiredCapacity=False`) so Auto Scaling immediately provisions a healthy replacement.
3. **Forensic EBS Snapshotting:** Captures a KMS-encrypted point-in-time snapshot of the root EBS volume tagged with `Forensic=true` and the GuardDuty finding ID.
4. **Network Quarantine:** Swaps the instance's ENI security group to `securex-quarantine-sg` (`0` inbound / `0` outbound rules) while leaving the instance running in isolation to preserve volatile memory (RAM) for forensic analysis.
5. **Time-Bounded Credential Revocation:** Attaches an inline `securexEmergencyDenyAll` policy (`aws:TokenIssueTime < containment_timestamp`) to invalidate any pre-containment stolen IMDS tokens without disrupting healthy or replacement instances sharing `securex-ec2-lab-role`.
6. **Instance Profile Disassociation:** Completely detaches the IAM instance profile from the quarantined host.

### Circuit Breaker Guardrail
To prevent an infinite *"replace-and-reinfect"* loop during a persistent compromise, isolation timestamps are tracked in **SSM Parameter Store** (`/securex/ir/circuit-breaker`). If **≥ 2 isolations occur within 600 seconds (10 minutes)**, the Lambda suspends ASG `Launch` processes and dispatches a `CRITICAL_CIRCUIT_BREAKER` SNS alert for manual SOC intervention.

---

## 🚀 Quick Start & Deployment

### Prerequisites
* AWS CLI v2 configured with appropriate deployment permissions in `us-east-1`
* AWS Systems Manager Session Manager Plugin installed locally
* Pre-baked hardened Golden AMI (`securex-golden-ami-v1`) running the internal web service on port `8000`

### 1. Deploy the Infrastructure Stack
Deploy the full CloudFormation stack from [`securex-full-stack.yaml`](securex-full-stack.yaml):

```bash
aws cloudformation deploy \
  --template-file securex-full-stack.yaml \
  --stack-name securex-prod-stack \
  --region us-east-1 \
  --capabilities CAPABILITY_NAMED_IAM
```

### 2. Access the Private Portal via SSM Port Forwarding
Connect securely from your local machine (`localhost:8080`) to the Internal ALB through the relay instance over PrivateLink:

```bash
aws ssm start-session \
  --target <RELAY_INSTANCE_ID> \
  --region us-east-1 \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "host=<INTERNAL_ALB_DNS>,portNumber=80,localPortNumber=8080"
```

---

## 📊 Validation & Live Containment Results

All six architectural domains were validated through automated security assertions and a live chaos simulation (`Backdoor:EC2/C&CActivity.B!DNS`, severity `8.9`):

* **6 / 6 Security Domains Passed:** Network isolation, IAM/KMS least privilege, S3 WORM/Macie, SSM PrivateLink access, GuardDuty/EventBridge routing, and automated containment.
* **1.54 Seconds Total Containment Time:** Verified via CloudWatch Logs (`+0.85s` Quarantine SG applied, `+0.95s` time-bounded deny policy attached, `+1.20s` IAM profile stripped, `+1.36s` SNS alert dispatched).
* **Zero Downtime:** The healthy Availability Zone continued serving traffic through `securex-internal-alb` uninterrupted while a clean replacement booted from `securex-golden-ami-v1`.

![Validation and Live Containment Timeline](diagrams/05-tests.png)

<div align="center">

[![Demo](https://img.shields.io/badge/▶_Demo-Watch_End--to--End_Live_Containment_Walkthrough-0969DA?style=for-the-badge&logo=google-drive&logoColor=white)](https://drive.google.com/file/d/1db15qMXkVin7n9uZ0vAJldyZqchXHNsr/view?usp=drive_link)

</div>

<details>
<summary><b>🧪 Click to view sample GuardDuty Test Payloads (Tiered Response)</b></summary>

#### 1. Medium Severity Event (`4.5` → Warning Email Only)
```json
{
  "version": "0",
  "id": "11111111-1111-1111-1111-111111111111",
  "detail-type": "GuardDuty Finding",
  "source": "aws.guardduty",
  "account": "471565333548",
  "region": "us-east-1",
  "detail": {
    "schemaVersion": "2.0",
    "id": "finding-low-001",
    "accountId": "471565333548",
    "region": "us-east-1",
    "type": "Recon:EC2/PortProbeUnprotectedPort",
    "severity": 4.5,
    "resource": {
      "resourceType": "Instance",
      "instanceDetails": {
        "instanceId": "i-07186296bb6722f1e"
      }
    }
  }
}
```

#### 2. High Severity Event (`8.9` → Full 6-Step Automated Containment)
```json
{
  "version": "0",
  "id": "33333333-3333-3333-3333-333333333333",
  "detail-type": "GuardDuty Finding",
  "source": "aws.guardduty",
  "account": "471565333548",
  "region": "us-east-1",
  "detail": {
    "schemaVersion": "2.0",
    "id": "finding-high-003",
    "accountId": "471565333548",
    "region": "us-east-1",
    "type": "Backdoor:EC2/C&CActivity.B!DNS",
    "severity": 8.9,
    "resource": {
      "resourceType": "Instance",
      "instanceDetails": {
        "instanceId": "i-07186296bb6722f1e"
      }
    }
  }
}
```
</details>

---

## 📂 Repository Structure

```text
secure-x-zero-trust-cloud-architecture/
├── Final-Stage-Handoffs/
│   ├── P1-Mohamed-Ayman-Network-and-Connectivity.md
│   ├── P2-Ahmed-Ehab-IAM-and-KMS.md
│   ├── P3-Donia-Elmasry-S3-Data-Protection-and-Macie.md
│   ├── P4-Ghada-AboElfadl-Hardened-EC2-Baseline.md
│   ├── P5-Youssef-Salem-Detection-Logging-and-Alerting.md
│   └── P6-Rana-Abdelsalam-Automated-Containment-and-MultiAZ-Orchestration.md
├── diagrams/
│   ├── 00-full-architecture.png
│   ├── 04-6-containment.png
│   └── 05-tests.png
├── securex-full-stack.yaml
└── README.md
```

---

## 💰 FinOps & Cost Analysis

The architecture was engineered and validated strictly within a **$50.00 lab budget** (~$12.00 consumed during baseline security stages prior to deploying the web tier):

| Resource | Configuration | Estimated Daily Cost (`us-east-1`) |
| :--- | :--- | :--- |
| **Internal Application Load Balancer** | `securex-internal-alb` (`$0.0225/hr` + LCU) | `~$0.54 / day` |
| **EC2 Compute (Auto Scaling Group)** | `2 × t3.micro` (`$0.0104/hr` each) | `~$0.50 / day` |
| **VPC Interface Endpoints** | `2 × PrivateLink` (`ssm`, `ssmmessages` @ `$0.01/hr` each) | `~$0.48 / day` |
| **EBS Encrypted Storage** | `2 running + Golden AMI snapshot` | `~$0.08 / day` |
| **AWS KMS** | `1 Customer Managed Key` (`$1.00/month`) | `~$0.03 / day` |
| **Total Running Cost** | **Full Multi-AZ Stack** | **`~$1.63 / day`** |

---

## 🔭 Known Limitations & Future Roadmap

| Current Architectural Trade-Off | Planned Enhancement |
| :--- | :--- |
| **Established TCP Connections:** Security group swaps block new connections immediately, while existing stateful connections time out gracefully. | Integrate **GuardDuty Runtime Monitoring** and host-level eBPF/iptables socket termination for instantaneous connection drops. |
| **Single-AZ SSM Endpoints & Single Relay:** SSM Interface Endpoints reside in one AZ, and admin port forwarding relies on a single relay instance. | Deploy SSM PrivateLink endpoints across both AZs and configure a multi-node relay target. |
| **Golden AMI Persistence:** If an application vulnerability exists inside `securex-golden-ami-v1`, replacement instances inherit it until patched. | Automate hardened Golden AMI pipelines using **EC2 Image Builder** with scheduled CVE patching. |
| **Containment Blast-Radius Cap:** Lambda permissions rely on ABAC tags (`AutoContain=true`) and resource ARNs. | Enforce an **IAM Permissions Boundary** on workload and IR roles to further cap privilege escalation paths. |

---

## 👥 Team & Attribution

Built by **Top1 Team** — **Digital Egypt Pioneers Initiative (DEPI) · AWS Security Cloud Computing Track**:

* **Rana Abdelsalam** — *Automated Containment (Lambda), Multi-AZ Orchestration, Validation & FinOps*
* **Mohamed Ayman** — *System Architecture & Zero-Trust VPC Networking*
* **Ahmed Ehab** — *IAM Least Privilege & KMS Key Management*
* **Donia Elmasry** — *S3 Object Lock (WORM), Forensic Storage & Amazon Macie*
* **Ghada AboElfadl** — *Hardened Golden AMI, Internal ALB & SSM Port Forwarding*
* **Youssef Salem** — *CloudTrail, VPC Flow Logs, GuardDuty & EventBridge Detection*

**Supervised by:** Eng. Ahmed Attia
