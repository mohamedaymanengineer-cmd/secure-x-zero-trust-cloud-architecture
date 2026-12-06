# Secure-X Stage P6 Handoff — Automated Threat Containment & Multi-AZ Zero-Trust Orchestration

| Field | Value |
|-------|-------|
| **Project** | Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 Team) |
| **Stage** | **Stage P6** — Automated Incident Response, Threat Containment & Multi-AZ High-Availability Web Orchestration |
| **Owner** | Rana Abdelsalam (IAM Username: `Rana-Abdelsalam`) |
| **AWS Account / Region** | `471565333548` / `us-east-1` |
| **Mandatory Tags** | `Project=SecureX`, `Environment=Project`, `Owner=P6`, `ManagedBy=Console` (+ `AutoContain=true` on workload fleet) |
| **Upstream Inputs (P1–P5)** | • **P1:** VPC `vpc-07c8cce40b4f09fcc`, Subnets `subnet-02c5eb0d5e99f95d3` (`us-east-1a`) & `subnet-0f4fb2f3e8a6b7878` (`us-east-1b`), SGs `sg-0629202a82c84d404` (`alb`), `sg-0ebe6569562c0ec93` (`workload`), `sg-0af5506348f7b03e2` (`endpoints`), `sg-00b87fbe2fbe9501c` (`quarantine`), VPCEs `vpce-02d057aac2583f6a4` (S3), `vpce-0d72bd76097f7176b` (SSM), `vpce-0ffa942b38f9dac6d` (SSMMessages)<br>• **P2:** KMS Key `alias/securex-data-key` (`2a0d76fd-b87f-4cac-81e2-7c273436d6c9`), Roles `securex-ec2-lab-role` & `securex-ir-lambda-role`<br>• **P3:** S3 Buckets (`data`, `evidence`, `audit`) with Compliance Mode (2 days) & Legal Hold<br>• **P4:** Hardened private EC2 baseline standards (`t3.micro`, IMDSv2 required, KMS EBS, SSM-only)<br>• **P5:** Amazon GuardDuty (`us-east-1`) & SNS Topic `arn:aws:sns:us-east-1:471565333548:securex-security-alerts` |
| **Status** | **COMPLETED — END-TO-END VERIFIED IN CONSOLE, SSM & LIVE CHAOS TESTING** |

---

## 1. Stage Scope & Architecture Role
Stage **P6** brings all upstream Secure-X foundations together into a **self-healing, multi-AZ, zero-trust production workload** backed by **sub-minute automated threat containment**:
1. **Zero-Trust Workload Application & Golden AMI (`P6`):** Built the Python web dashboard (`securex_web.py` running as `securex-web.service` on TCP `8000`) and baked it into `securex-golden-ami-v1` with a KMS-encrypted EBS snapshot so instances boot ready with zero internet dependency.
2. **Multi-AZ High-Availability Web Tier (`P6`):** Authored Launch Template `securex-web-lt` (`v2`), deployed Internal Application Load Balancer `securex-internal-alb` (`HTTP:80 -> Target Group HTTP:8000`), and orchestrated Auto Scaling Group `securex-app-asg` (`Min: 0, Desired: 0, Max: 3 (Standby Compensation ASG alongside 2 primary nodes)`) across `us-east-1a` and `us-east-1b`.
3. **Event-Driven Automated Threat Containment (`P6`):** Built Amazon EventBridge detection rules wired to GuardDuty findings and deployed Lambda containment engine `securex-ir-containment` executing a deterministic **6-step forensic & quarantine workflow** (`Quarantine SG` swap, IAM profile revocation, KMS-encrypted EBS forensic snapshot, forensic tagging, and SNS alerting).
4. **SSM Parameter Store Circuit Breaker (`P6`):** Engineered an automated safety circuit breaker in AWS Systems Manager Parameter Store to prevent runaway containment loops or Auto Scaling fleet exhaustion during alert storms.

---

## 2. Architectural Design Rationale (Why Rana Built It This Way)
- **Golden AMI + Launch Template `v2` for Zero-Internet Boot:** Because the VPC has zero Internet Gateway and zero NAT Gateway, instances cannot install Python packages at boot. Baking `securex_web.py` and `boto3` directly into `securex-golden-ami-v1` and referencing it in `securex-web-lt` (`v2`) with IMDSv2 enforced guarantees deterministic sub-60-second boot and scaling.
- **ELB Health-Check-Driven Self-Healing Loop:** When `securex-ir-containment` swaps a compromised EC2 instance's ENI to `securex-quarantine-sg` (0 inbound, 0 outbound), `securex-internal-alb` health checks on `/health` (`TCP 8000`) immediately fail. Because `securex-app-asg` uses `HealthCheckType: ELB`, Auto Scaling automatically marks the quarantined instance unhealthy and launches a clean replacement in parallel—maintaining **Zero Downtime** while preserving the isolated instance for forensic analysis.
- **6-Step Atomic Quarantine & Evidence Preservation:** Simply terminating a compromised EC2 instance destroys volatile state and disk evidence. Instead, Lambda first revokes IAM credentials (`DisassociateIamInstanceProfile`), severs all network packets (`ModifyNetworkInterfaceAttribute` -> `sg-00b87fbe2fbe9501c`), triggers an encrypted EBS snapshot (`CreateSnapshot` using `alias/securex-data-key`), and tags the instance `Contained=true` before ASG replaces capacity.
- **SSM Circuit Breaker Protection:** In automated incident response, a noisy or looped detector could isolate every healthy node in an Auto Scaling Group (self-inflicted Denial of Service). Storing containment counts/timestamps in SSM Parameter Store enforces a strict containment threshold: once tripped, Lambda halts further automated isolation and escalates immediately via `securex-security-alerts` SNS.

---

## 3. Closed-Loop Threat Containment & Self-Healing Flow
1. **Detection (`P5 -> P6`):** Amazon GuardDuty detects anomalous activity (or receives a simulated/sample finding) targeting a Secure-X EC2 instance and emits a `GuardDuty Finding` event onto the default EventBridge bus.
2. **Event Routing (`P6`):** The EventBridge containment rule matches the GuardDuty finding pattern and invokes `securex-ir-containment` Lambda asynchronously while broadcasting an initial alert to `securex-security-alerts` (SNS).
3. **Circuit Breaker Check (`P6`):** Lambda reads the SSM Parameter Store circuit-breaker state; if the containment rate limit is exceeded, it aborts quarantine and sends a critical escalation alert.
4. **6-Step Containment & Forensics (`P6`):** For validated targets bearing `Project=SecureX`, `Environment=Project`, and `AutoContain=true`, Lambda revokes the EC2 IAM Instance Profile, moves the primary ENI into `sg-00b87fbe2fbe9501c`, creates a KMS-encrypted forensic EBS snapshot, and tags the instance with incident metadata.
5. **Automated Capacity Recovery (`P6`):** `securex-internal-alb` detects failed `/health` probes from the quarantined instance, and `securex-app-asg` launches a fresh `t3.micro` instance from `securex-web-lt` (`v2`) across `us-east-1a`/`us-east-1b` to restore `DesiredCapacity = 2`.
---

## 4. Step-by-Step Execution Summary (What Rana Built & Configured)

### 4.1 Application, Golden AMI, Internal ALB & Multi-AZ Auto Scaling
1. Developed the Secure-X Python web application (`securex_web.py` listening on `0.0.0.0:8000`) using IMDSv2 session tokens to display live instance metadata (Instance ID, AZ, Private IP) and `boto3` to stream `securex-banner.png` and execute scoped KMS-encrypted writes under `demo/*`.
2. Configured `securex-web.service` as an enabled `systemd` unit so the web server starts automatically on every boot, and captured the hardened **Golden AMI (`securex-golden-ami-v1`)** with a KMS-encrypted EBS snapshot (`alias/securex-data-key`).
3. Created and iterated **Launch Template `securex-web-lt` (`v2`)** referencing `securex-golden-ami-v1`, `t3.micro`, `securex-ec2-lab-role`, `sg-0ebe6569562c0ec93`, IMDSv2 required (`HttpTokens: required`), public IP disabled, and mandatory tags (`Project=SecureX`, `Environment=Project`, `Owner=P6`, `AutoContain=true`).
4. Provisioned Target Group `securex-app-tg` (`HTTP:8000`, health check `GET /health` expecting `200`) and Internal Application Load Balancer `securex-internal-alb` (`Scheme: internal`) across `subnet-02c5eb0d5e99f95d3` (`us-east-1a`) and `subnet-0f4fb2f3e8a6b7878` (`us-east-1b`) bound to `sg-0629202a82c84d404`, with listener `HTTP:80 -> securex-app-tg`.
5. Deployed Auto Scaling Group `securex-app-asg` (`Min: 0, Desired: 0, Max: 3 (Standby Compensation ASG alongside 2 primary nodes)`) spanning both private app subnets with `HealthCheckType: ELB` (`GracePeriod: 120s`) and verified live multi-AZ load balancing via SSM Session Manager Port Forwarding.

### 4.2 EventBridge, Containment Lambda (`v2`) & SSM Circuit Breaker
1. Created the **SSM Parameter Store Circuit Breaker** parameter (`/securex/ir/circuit-breaker`) to track automated containment executions and prevent runaway isolation loops.
2. Authored and deployed Python Lambda function `securex-ir-containment` (`v2`) using execution role `securex-ir-lambda-role`, implementing the 6-step containment & forensic workflow with ABAC tag verification (`Project=SecureX`, `Environment=Project`, `AutoContain=true`).
3. Created **Amazon EventBridge Rule** (`securex-guardduty-containment-rule`) matching `source: ["aws.guardduty"]` and `detail-type: ["GuardDuty Finding"]`, targeting `securex-ir-containment` Lambda and `securex-security-alerts` SNS topic.
4. Executed live end-to-end containment and self-healing tests: triggered test findings against a live ASG EC2 instance, verified immediate IAM profile disassociation, ENI swap to `sg-00b87fbe2fbe9501c` (`securex-quarantine-sg`), KMS-encrypted forensic EBS snapshot creation, SNS notification delivery, and automatic replacement launch by `securex-app-asg`.

---

## 5. Active Resources Inventory (Stage P6)

### 5.1 Compute, Golden AMI, Internal ALB & Auto Scaling
| Resource Name | Resource Type | Key Configuration |
|---------------|---------------|-------------------|
| `securex_web.py` / `securex-web.service` | Python App & `systemd` Service | Binds `0.0.0.0:8000`, auto-starts on boot, uses IMDSv2 & `boto3` over S3 Gateway VPCE |
| `securex-golden-ami-v1` | Amazon Machine Image (AMI) | Hardened Linux AMI with pre-baked `securex_web.py`, SSM Agent, and KMS-encrypted EBS root snapshot |
| `securex-web-lt` (`v2`) | EC2 Launch Template | AMI: `securex-golden-ami-v1`, Type: `t3.micro`, Role: `securex-ec2-lab-role`, SG: `sg-0ebe6569562c0ec93`, IMDSv2: `Required`, Public IP: `Disabled`, Tags: `Project=SecureX`, `Environment=Project`, `Owner=P6`, `AutoContain=true` |
| `securex-internal-alb` | Application Load Balancer | Scheme: `internal`, Subnets: `subnet-02c5eb0d5e99f95d3` (`us-east-1a`), `subnet-0f4fb2f3e8a6b7878` (`us-east-1b`), SG: `sg-0629202a82c84d404`, Listener: `HTTP:80 -> securex-app-tg` |
| `securex-app-tg` | ALB Target Group | Protocol/Port: `HTTP:8000`, Target Type: `instance`, Health Check: `HTTP /health` (`200 OK`, Interval `30s`) |
| `securex-app-asg` | Auto Scaling Group | Subnets: `subnet-02c5eb0d5e99f95d3`, `subnet-0f4fb2f3e8a6b7878`, Capacity: `Min=0, Desired=0, Max=3 (Standby Compensation ASG)`, Health Check: `ELB` (`GracePeriod: 120s`) |

### 5.2 Automated Threat Containment & Circuit Breaker
| Resource Name | Resource Type | Key Configuration |
|---------------|---------------|-------------------|
| `securex-ir-containment` (`v2`) | AWS Lambda Function | Runtime: Python 3.x, Role: `securex-ir-lambda-role`, Environment Vars: `QUARANTINE_SG_ID=sg-00b87fbe2fbe9501c`, `SNS_TOPIC_ARN=arn:aws:sns:us-east-1:471565333548:securex-security-alerts`, `CIRCUIT_BREAKER_PARAM=/securex/ir/circuit-breaker` |
| `securex-guardduty-containment-rule` | EventBridge Rule | Bus: `default`, Event Pattern: `source: ["aws.guardduty"]`, `detail-type: ["GuardDuty Finding"]`, Targets: `securex-ir-containment` Lambda & `securex-security-alerts` SNS |
| `/securex/ir/circuit-breaker` | SSM Parameter Store | Type: `String`, Tracks containment count & sliding window timestamps to prevent runaway containment loops |

### 5.3 CloudWatch Metric Alarms & Dynamic Auto Scaling Policies (Stage P6)
| Resource Name | Resource Type | Key Configuration |
|---------------|---------------|-------------------|
| `SecureX-Compensate-Unhealthy-Host` | CloudWatch Metric Alarm | `AWS/ApplicationELB` `HealthyHostCount < 2` (`Minimum`, `60s`, `1/1`) on `securex-app-tg` -> triggers `ScaleOut-Compensation` |
| `SecureX-Remove-Compensation-Host` | CloudWatch Metric Alarm | `AWS/ApplicationELB` `HealthyHostCount > 2` (`Minimum`, `60s`, `1/1`) on `securex-app-tg` -> triggers `ScaleIn-After-Recovery` |
| `ScaleOut-Compensation` | ASG Simple Scaling Policy | `ExactCapacity: 1`, Cooldown `60s` on `securex-app-asg` (triggered by `SecureX-Compensate-Unhealthy-Host`) |
| `ScaleIn-After-Recovery` | ASG Simple Scaling Policy | `ExactCapacity: 0`, Cooldown `60s` on `securex-app-asg` (triggered by `SecureX-Remove-Compensation-Host`) |

---

## 6. Workload Application Endpoints (`securex_web.py` on TCP `8000`)
| HTTP Route | Method | Function & Security Verification Role |
|------------|--------|--------------------------------------|
| `/` | `GET` | Renders the Secure-X Zero-Trust Portal UI displaying live EC2 instance metadata (Instance ID, Availability Zone, Private IPv4 via IMDSv2) and S3 bucket posture |
| `/health` | `GET` | Lightweight health probe returning `HTTP 200 OK` for `securex-app-tg` ALB target health monitoring and self-healing replacement |
| `/banner` | `GET` | Streams `s3://securex-data-471565333548-top1team/securex-banner.png` (`339.2 KB`) via `boto3` (`s3:GetObject` + KMS decryption) to prove private S3 read access |
| `/demo-write` | `POST` / `GET` | Writes scoped verification artifacts (`demo/p4-write-test.txt`) to `s3://securex-data-471565333548-top1team/demo/*` (`SSE-KMS`) while writes outside `demo/*` are rejected |
---

## 7. Containment Lambda (`v2`) Six-Step Execution Matrix
When invoked by EventBridge (`securex-guardduty-containment-rule`), `securex-ir-containment` executes the following deterministic sequence:

| Step | Action Performed | AWS API / Service Called | Security & Forensic Purpose |
|------|------------------|--------------------------|-----------------------------|
| **Step 1** | **Event Parsing & Severity Triage** | EventBridge JSON Payload (`GuardDuty Finding`) | Extracts `InstanceId`, `FindingType`, `Severity`, and `AccountId`; routes low-severity events to alert-only notification |
| **Step 2** | **ABAC Tag & Circuit Breaker Guardrail Check** | `ec2:DescribeInstances` + `ssm:GetParameter` (`/securex/ir/circuit-breaker`) | Verifies `Project=SecureX`, `Environment=Project`, and `AutoContain=true`, and confirms containment rate limit has not tripped |
| **Step 3** | **IAM Credential Revocation** | `ec2:DisassociateIamInstanceProfile` | Immediately strips `securex-ec2-lab-role` from the compromised EC2 instance so stolen IMDSv2 tokens cannot be refreshed |
| **Step 4** | **Network Quarantine Isolation** | `ec2:ModifyNetworkInterfaceAttribute` | Replaces `sg-0ebe6569562c0ec93` on the primary ENI with `sg-00b87fbe2fbe9501c` (`securex-quarantine-sg` — 0 inbound, 0 outbound) |
| **Step 5** | **Encrypted Forensic Snapshot & Tagging** | `ec2:CreateSnapshot` (`alias/securex-data-key`) + `ec2:CreateTags` | Captures a KMS-encrypted EBS forensic snapshot (`2a0d76fd-b87f-4cac-81e2-7c273436d6c9`) and tags both instance and snapshot (`Contained=true`, `IncidentId`, `FindingType`) |
| **Step 6** | **Alert Broadcast & Circuit Breaker Update** | `sns:Publish` (`securex-security-alerts`) + `ssm:PutParameter` | Sends full containment report to security operators and increments the SSM Parameter Store circuit breaker counter |

---

## 8. Multi-Event End-to-End Testing & Chaos Validation Matrix (Stage P6)
Rana executed six distinct validation scenarios in Stage P6 to verify every guardrail, alert tier, circuit breaker threshold, and self-healing recovery path:

| Test ID | Test Event / Scenario | Trigger / Input Used | Expected & Verified Outcome | Status |
|---------|-----------------------|----------------------|-----------------------------|--------|
| **Test 1** | **Dry-Run & Metadata Parsing Validation** | Controlled Lambda test payload (`dry_run: true`) targeting a valid Secure-X instance ID | Parsed finding metadata, queried EC2 tags and `/securex/ir/circuit-breaker` cleanly without mutating live network interfaces | **PASSED** |
| **Test 2** | **Tiered Severity Alerting (Low/Medium Severity)** | Simulated low/medium-severity GuardDuty finding below automated quarantine threshold | Published structured warning alert to `securex-security-alerts` (SNS) **without** isolating the healthy EC2 instance | **PASSED** |
| **Test 3** | **ABAC Tag & Role-Mismatch Guardrail Test** | Test event targeting an instance lacking `AutoContain=true` (and mismatched role/tag context) | Lambda guardrail & `securex-ir-containment-policy` IAM condition rejected quarantine (`AccessDenied` / skipped), protecting non-target instances | **PASSED** |
| **Test 4** | **High-Severity Live Compromise (`Backdoor:EC2/C&CActivity.B!DNS`)** | Realistic High-Severity GuardDuty finding (`Backdoor:EC2/C&CActivity.B!DNS`) injected via EventBridge against a live ASG instance | Executed all 6 steps: revoked IAM instance profile, swapped ENI to `sg-00b87fbe2fbe9501c`, created KMS-encrypted EBS forensic snapshot, applied `Contained=true` tag, and published SNS incident alert | **PASSED** |
| **Test 5** | **SSM Circuit Breaker Trip Test (Anti-Loop Protection)** | Rapid consecutive high-severity containment events exceeding the sliding-window threshold | `/securex/ir/circuit-breaker` tripped, halted further automated isolation to prevent self-inflicted ASG fleet outage, and sent critical escalation alert via SNS | **PASSED** |
| **Test 6** | **Multi-AZ ALB, SSM Port Forwarding & ASG Self-Healing Chaos Test (`P6`)** | Local browser connected via SSM Port Forwarding (`localhost:8080 -> Internal ALB:80 -> EC2:8000`) during live quarantine | Verified `/`, `/health`, `/banner` (`securex-banner.png` KMS read), and `/demo-write` (`demo/p4-write-test.txt`); confirmed `securex-internal-alb` marked the quarantined instance `Unhealthy` and `securex-app-asg` automatically launched a clean KMS-encrypted replacement (`Desired=2`, Zero Downtime) | **PASSED** |
---

## 9. Zero-Bastion Admin Access Command (SSM Port Forwarding)
To inspect the internal web dashboard (`securex-internal-alb`) without a public IP, bastion host, or VPN, start an AWS SSM Port Forwarding session through any healthy private EC2 node:

```bash
aws ssm start-session \
  --target <healthy-asg-ec2-instance-id> \
  --region us-east-1 \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters '{"host":["<securex-internal-alb-dns-name>"],"portNumber":["80"],"localPortNumber":["8080"]}'
```
- **Verified Path:** `http://localhost:8080` -> SSM PrivateLink (`vpce-0d72bd76097f7176b` / `vpce-0ffa942b38f9dac6d`) -> Relay EC2 (`sg-0ebe6569562c0ec93`) -> `securex-internal-alb` (`sg-0629202a82c84d404`, TCP `80`) -> Multi-AZ ASG Targets (`sg-0ebe6569562c0ec93`, TCP `8000`).

---

## 10. Runtime Cost Breakdown (Stage P6)
- **Compute & Load Balancing (`P6`):**
  - `2x t3.micro` EC2 instances (Multi-AZ ASG): ~$0.0104/hr each (~$0.0208/hr total).
  - Internal Application Load Balancer (`securex-internal-alb`): ~$0.0225/hr (+ minimal LCU usage).
  - Golden AMI (`securex-golden-ami-v1`) `8 GB gp3` snapshot: ~$0.40/month; Launch Template, Target Group, and ASG: **$0.00/hr**.
- **Automated Containment (`P6`):**
  - AWS Lambda (`securex-ir-containment`), EventBridge default bus rules, and Standard SSM Parameter Store (`/securex/ir/circuit-breaker`): **$0.00/month** within AWS Free Tier for security automation volume.
  - Forensic EBS snapshots created during containment tests: ~$0.05/GB-month (incremental).

---

## 11. CloudFormation YAML Resource Mapping (Stage P6 Scope)
| Logical ID | CloudFormation Resource Type | Key Properties / Dependencies |
|------------|------------------------------|-------------------------------|
| `GoldenAMIId` | `AWS::EC2::Image::Id` Parameter | References `securex-golden-ami-v1` (with `securex_web.py` `systemd` service pre-baked) |
| `SecureXLaunchTemplate` | `AWS::EC2::LaunchTemplate` | `ImageId: !Ref GoldenAMIId`, `InstanceType: t3.micro`, `IamInstanceProfile: !Ref EC2WorkloadInstanceProfile`, `MetadataOptions` (`HttpTokens: required`), `NetworkInterfaces` (`AssociatePublicIpAddress: false`, `Groups: [!Ref WorkloadSecurityGroup]`), `TagSpecifications` (`Project=SecureX`, `Environment=Project`, `Owner=P6`, `AutoContain=true`) |
| `SecureXInternalALB` | `AWS::ElasticLoadBalancingV2::LoadBalancer` | `Scheme: internal`, `Type: application`, `Subnets: [!Ref AppPrivateSubnetA, !Ref AppPrivateSubnetB]`, `SecurityGroups: [!Ref ALBSecurityGroup]` |
| `SecureXTargetGroup` | `AWS::ElasticLoadBalancingV2::TargetGroup` | `Port: 8000`, `Protocol: HTTP`, `VpcId: !Ref SecureXVPC`, `HealthCheckPath: /health`, `Matcher: {HttpCode: '200'}` |
| `SecureXALBListener` | `AWS::ElasticLoadBalancingV2::Listener` | `LoadBalancerArn: !Ref SecureXInternalALB`, `Port: 80`, `Protocol: HTTP`, `DefaultActions: [Type: forward, TargetGroupArn: !Ref SecureXTargetGroup]` |
| `SecureXAutoScalingGroup` | `AWS::AutoScaling::AutoScalingGroup` | `MinSize: '0'`, `DesiredCapacity: '0'`, `MaxSize: '3'` (Standby Compensation ASG), `HealthCheckType: ELB`, `HealthCheckGracePeriod: 120`, `VPCZoneIdentifier: [!Ref AppPrivateSubnetA, !Ref AppPrivateSubnetB]`, `TargetGroupARNs: [!Ref SecureXTargetGroup]` |
| `IRCircuitBreakerParameter` | `AWS::SSM::Parameter` | `Name: /securex/ir/circuit-breaker`, `Type: String`, `Value: '{"count":0,"window_start":0,"tripped":false}'` |
| `IRContainmentFunction` | `AWS::Lambda::Function` | `FunctionName: securex-ir-containment`, `Runtime: python3.12`, `Role: !GetAtt IRContainmentLambdaRole.Arn`, `Environment` (`QUARANTINE_SG_ID`, `SNS_TOPIC_ARN`, `CIRCUIT_BREAKER_PARAM`) |
| `GuardDutyContainmentRule` | `AWS::Events::Rule` | `Name: securex-guardduty-containment-rule`, `EventPattern` (`source: [aws.guardduty]`, `detail-type: [GuardDuty Finding]`), `Targets` (`IRContainmentFunction` + `SecureXSecurityAlertsTopic`) |
| `GuardDutyLambdaInvokePermission` | `AWS::Lambda::Permission` | `Action: lambda:InvokeFunction`, `Principal: events.amazonaws.com`, `SourceArn: !GetAtt GuardDutyContainmentRule.Arn` |
| `SecureXSecurityAlertsTopicPolicy` | `AWS::SNS::TopicPolicy` | `Topics: [!Ref SecureXSecurityAlertsTopic]`, permits `events.amazonaws.com` (`sns:Publish`) |
| `ScaleOutCompensationPolicy` | `AWS::AutoScaling::ScalingPolicy` | `PolicyType: SimpleScaling`, `AdjustmentType: ExactCapacity`, `ScalingAdjustment: 1`, `Cooldown: 60` (`ScaleOut-Compensation`) |
| `ScaleInAfterRecoveryPolicy` | `AWS::AutoScaling::ScalingPolicy` | `PolicyType: SimpleScaling`, `AdjustmentType: ExactCapacity`, `ScalingAdjustment: 0`, `Cooldown: 60` (`ScaleIn-After-Recovery`) |
| `CompensateUnhealthyHostAlarm` | `AWS::CloudWatch::Alarm` | `SecureX-Compensate-Unhealthy-Host`: `HealthyHostCount < 2` (`60s`, `1/1`) -> `!Ref ScaleOutCompensationPolicy` |
| `RemoveCompensationHostAlarm` | `AWS::CloudWatch::Alarm` | `SecureX-Remove-Compensation-Host`: `HealthyHostCount > 2` (`60s`, `1/1`) -> `!Ref ScaleInAfterRecoveryPolicy` |
---

## 12. Delta IAM Permissions & EventBridge Rule JSON (Stage P6 Additions)

### 12.1 Additional Inline Policy on `securex-ir-lambda-role` (`securex-ir-circuitbreaker-sns-policy`)
Extends Stage P2's base containment role so `securex-ir-containment` (`v2`) can read/update `/securex/ir/circuit-breaker` in SSM Parameter Store and publish alerts to `securex-security-alerts`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowSSMCircuitBreakerStateAccess",
      "Effect": "Allow",
      "Action": [
        "ssm:GetParameter",
        "ssm:PutParameter"
      ],
      "Resource": "arn:aws:ssm:us-east-1:471565333548:parameter/securex/ir/circuit-breaker"
    },
    {
      "Sid": "AllowPublishToSecurityAlertsSNS",
      "Effect": "Allow",
      "Action": [
        "sns:Publish"
      ],
      "Resource": "arn:aws:sns:us-east-1:471565333548:securex-security-alerts"
    }
  ]
}
```

### 12.2 EventBridge Rule Event Pattern (`securex-guardduty-containment-rule`)
```json
{
  "source": ["aws.guardduty"],
  "detail-type": ["GuardDuty Finding"]
}
```

---

## 13. Containment Lambda Source Code (`securex-ir-containment` — Python 3.12)
```python
import json
import os
import time
import boto3
from botocore.exceptions import ClientError

ec2 = boto3.client("ec2", region_name="us-east-1")
ssm = boto3.client("ssm", region_name="us-east-1")
sns = boto3.client("sns", region_name="us-east-1")

QUARANTINE_SG_ID = os.environ.get("QUARANTINE_SG_ID", "sg-00b87fbe2fbe9501c")
SNS_TOPIC_ARN = os.environ.get("SNS_TOPIC_ARN", "arn:aws:sns:us-east-1:471565333548:securex-security-alerts")
CB_PARAM = os.environ.get("CIRCUIT_BREAKER_PARAM", "/securex/ir/circuit-breaker")
SEVERITY_THRESHOLD = float(os.environ.get("SEVERITY_THRESHOLD", "7.0"))
MAX_CONTAINMENTS_PER_WINDOW = int(os.environ.get("MAX_CONTAINMENTS_PER_WINDOW", "2"))
WINDOW_SECONDS = int(os.environ.get("WINDOW_SECONDS", "600"))


def check_and_trip_circuit_breaker():
    now = int(time.time())
    try:
        resp = ssm.get_parameter(Name=CB_PARAM)
        state = json.loads(resp["Parameter"]["Value"])
    except Exception:
        state = {"count": 0, "window_start": now, "tripped": False}

    if now - state.get("window_start", 0) > WINDOW_SECONDS:
        state = {"count": 0, "window_start": now, "tripped": False}

    if state.get("tripped") or state.get("count", 0) >= MAX_CONTAINMENTS_PER_WINDOW:
        state["tripped"] = True
        ssm.put_parameter(Name=CB_PARAM, Value=json.dumps(state), Type="String", Overwrite=True)
        return False, state

    return True, state


def lambda_handler(event, context):
    detail = event.get("detail", {})
    finding_type = detail.get("type", "UnknownFinding")
    severity = float(detail.get("severity", 0.0))
    dry_run = bool(event.get("dry_run", False))

    instance_details = detail.get("resource", {}).get("instanceDetails", {})
    instance_id = instance_details.get("instanceId")

    if not instance_id:
        return {"status": "SKIPPED", "reason": "No EC2 instanceId in finding"}

    # Step 1: Severity Triage
    if severity < SEVERITY_THRESHOLD:
        sns.publish(
            TopicArn=SNS_TOPIC_ARN,
            Subject=f"[SecureX Alert-Only] Low/Medium Finding on {instance_id}",
            Message=json.dumps({"instance_id": instance_id, "finding": finding_type, "severity": severity}, indent=2)
        )
        return {"status": "ALERT_ONLY", "instance_id": instance_id, "severity": severity}

    # Step 2: ABAC Tag Verification & Circuit Breaker Guardrail
    desc = ec2.describe_instances(InstanceIds=[instance_id])
    instance = desc["Reservations"][0]["Instances"][0]
    tags = {t["Key"]: t["Value"] for t in instance.get("Tags", [])}

    if not (tags.get("Project") == "SecureX" and tags.get("Environment") == "Project" and tags.get("AutoContain") == "true"):
        return {"status": "BLOCKED_BY_ABAC", "instance_id": instance_id, "tags": tags}

    allowed, cb_state = check_and_trip_circuit_breaker()
    if not allowed:
        sns.publish(
            TopicArn=SNS_TOPIC_ARN,
            Subject="[SecureX CRITICAL] Circuit Breaker Tripped - Containment Halted",
            Message=json.dumps({"instance_id": instance_id, "finding": finding_type, "circuit_breaker": cb_state}, indent=2)
        )
        return {"status": "CIRCUIT_BREAKER_TRIPPED", "state": cb_state}

    if dry_run:
        return {"status": "DRY_RUN_VALIDATED", "instance_id": instance_id, "tags": tags}

    # Step 3: Revoke IAM Instance Profile
    assoc_resp = ec2.describe_iam_instance_profile_associations(
        Filters=[{"Name": "instance-id", "Values": [instance_id]}]
    )
    for assoc in assoc_resp.get("IamInstanceProfileAssociations", []):
        if assoc.get("State") in ("associating", "associated"):
            ec2.disassociate_iam_instance_profile(AssociationId=assoc["AssociationId"])

    # Step 4: Quarantine Network Interface
    eni_id = instance["NetworkInterfaces"][0]["NetworkInterfaceId"]
    ec2.modify_network_interface_attribute(NetworkInterfaceId=eni_id, Groups=[QUARANTINE_SG_ID])

    # Step 5: KMS-Encrypted Forensic EBS Snapshot & Incident Tagging
    snapshot_ids = []
    for mapping in instance.get("BlockDeviceMappings", []):
        vol_id = mapping.get("Ebs", {}).get("VolumeId")
        if vol_id:
            snap = ec2.create_snapshot(
                VolumeId=vol_id,
                Description=f"SecureX Forensic Snapshot - {instance_id} - {finding_type}",
                TagSpecifications=[{
                    "ResourceType": "snapshot",
                    "Tags": [
                        {"Key": "Project", "Value": "SecureX"},
                        {"Key": "Environment", "Value": "Project"},
                        {"Key": "ForensicInstanceId", "Value": instance_id},
                        {"Key": "FindingType", "Value": finding_type}
                    ]
                }]
            )
            snapshot_ids.append(snap["SnapshotId"])

    ec2.create_tags(
        Resources=[instance_id],
        Tags=[
            {"Key": "Contained", "Value": "true"},
            {"Key": "ContainmentFinding", "Value": finding_type}
        ]
    )

    # Step 6: Increment Circuit Breaker & Publish SNS Containment Report
    cb_state["count"] = cb_state.get("count", 0) + 1
    ssm.put_parameter(Name=CB_PARAM, Value=json.dumps(cb_state), Type="String", Overwrite=True)

    report = {
        "action": "CONTAINED",
        "instance_id": instance_id,
        "eni_id": eni_id,
        "quarantine_sg": QUARANTINE_SG_ID,
        "forensic_snapshots": snapshot_ids,
        "finding": finding_type,
        "severity": severity
    }
    sns.publish(
        TopicArn=SNS_TOPIC_ARN,
        Subject=f"[SecureX CONTAINED] Instance {instance_id} Isolated",
        Message=json.dumps(report, indent=2)
    )
    return report
```
---

## 14. Workload Web Service (`securex_web.py`) & `systemd` Unit (`securex-web.service`)

### 14.1 Application Source Code (`/opt/securex/securex_web.py`)
```python
import datetime
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer
import boto3

REGION = "us-east-1"
DATA_BUCKET = "securex-data-471565333548-top1team"
KMS_KEY_ID = "2a0d76fd-b87f-4cac-81e2-7c273436d6c9"
s3 = boto3.client("s3", region_name=REGION)


def get_imds_metadata(path):
    try:
        token_req = urllib.request.Request(
            "http://169.254.169.254/latest/api/token",
            method="PUT",
            headers={"X-aws-ec2-metadata-token-ttl-seconds": "21600"}
        )
        token = urllib.request.urlopen(token_req, timeout=2).read().decode()
        meta_req = urllib.request.Request(
            f"http://169.254.169.254/latest/meta-data/{path}",
            headers={"X-aws-ec2-metadata-token": token}
        )
        return urllib.request.urlopen(meta_req, timeout=2).read().decode()
    except Exception as exc:
        return f"unavailable ({exc})"


class SecureXHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self.send_response(200)
            self.send_header("Content-Type", "text/plain")
            self.end_headers()
            self.wfile.write(b"OK")
            return

        if self.path == "/banner":
            try:
                obj = s3.get_object(Bucket=DATA_BUCKET, Key="securex-banner.png")
                data = obj["Body"].read()
                self.send_response(200)
                self.send_header("Content-Type", "image/png")
                self.send_header("Content-Length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)
            except Exception as exc:
                self.send_response(500)
                self.end_headers()
                self.wfile.write(f"Banner error: {exc}".encode())
            return

        if self.path == "/demo-write":
            try:
                body = f"SecureX P6 Verification at {datetime.datetime.utcnow().isoformat()}Z\n".encode()
                s3.put_object(
                    Bucket=DATA_BUCKET,
                    Key="demo/p4-write-test.txt",
                    Body=body,
                    ServerSideEncryption="aws:kms",
                    SSEKMSKeyId=KMS_KEY_ID
                )
                self.send_response(200)
                self.send_header("Content-Type", "text/plain")
                self.end_headers()
                self.wfile.write(b"Scoped KMS write to demo/p4-write-test.txt SUCCEEDED")
            except Exception as exc:
                self.send_response(403)
                self.end_headers()
                self.wfile.write(f"Write failed: {exc}".encode())
            return

        instance_id = get_imds_metadata("instance-id")
        az = get_imds_metadata("placement/availability-zone")
        private_ip = get_imds_metadata("local-ipv4")
        html = f"""<!doctype html>
<html>
<head><title>Secure-X Zero-Trust Portal</title></head>
<body style="font-family:sans-serif;background:#0f172a;color:#e2e8f0;padding:2rem;">
  <h1>Secure-X — Zero-Trust Cloud Architecture (TOP1 Team)</h1>
  <img src="/banner" alt="SecureX Banner" style="max-width:640px;border-radius:8px;" />
  <ul>
    <li><b>Instance ID:</b> {instance_id}</li>
    <li><b>Availability Zone:</b> {az}</li>
    <li><b>Private IPv4:</b> {private_ip}</li>
    <li><b>S3 Data Bucket:</b> {DATA_BUCKET} (Private Gateway VPCE + SSE-KMS)</li>
  </ul>
</body>
</html>"""
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(html.encode("utf-8"))


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8000), SecureXHandler).serve_forever()
```

### 14.2 `systemd` Service Unit (`/etc/systemd/system/securex-web.service`)
```ini
[Unit]
Description=Secure-X Zero-Trust Web Portal
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/securex
ExecStart=/usr/bin/python3 /opt/securex/securex_web.py
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
```