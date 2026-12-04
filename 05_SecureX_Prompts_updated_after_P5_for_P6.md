# **SecureX — Six AI Prompts and Sequential Handoff Guide** 

Project: Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment 

Team: TOP1 team 

AWS account: 471565333548 

Region: us-east-1 — US East (N. Virginia) 

Resource prefix: securex 

Unique suffix: top1team 

Total budget: Maximum USD 50 

Expected project duration: Approximately 40 days 

This is a lab / proof of concept. The full architecture has not been costed, and continuous operation for 40 days is not guaranteed to fit within USD 50. Paid resources require a cost review (price, operating period, planned deletion). Temporary test resources are pre-approved by their stage owner (USER-CONFIRMED for P4 and P5, now finished); anything that keeps running after testing needs approval, and P6 needs approval for every paid resource unless their stage owner records a pre-approval. 

## **1. Team Responsibilities** 

1. P1 — Network and private connectivity: Mohamed Ayman (COMPLETED). 

2. P2 — IAM service roles and KMS: Ahmed Ehab (COMPLETED, closed). 

3. P3 — S3, Object Lock, and Macie: Donia Elmasry (COMPLETED, closed). 

4. P4 — EC2 workload and connectivity tests: Ghada AboElfadl (COMPLETED, handoff v05). 

5. P5 — Detection, logging, and alerts: Youssef (COMPLETED, handoff v06). 

6. P6 — Automated containment and final validation: team assignment pending (CURRENT). Work proceeds sequentially. A later participant must not invent missing resources or assume that earlier instructions were executed. Earlier stages are closed by team decision: whoever needs a change to an earlier-stage resource makes it and records it in their own handoff. 

## **2. What Each Person Sends to Their AI Model (Direct Copy-Paste** 

Workflow) 

1. Upload the latest SecureX-Handoff PDF (currently the consolidated v06, together with the P2 handoff v03.1 with errata after P4 and P5, and the P6 Task Sheet) to the AI chat. 

2. Copy Section 3 below (Common Instructions). 

3. Copy your assigned Stage Prompt (from Sections 4–9 below). 

4. Copy the Handoff Context block from the Handoff PDF (fill in your Name and IAM username). 

5. Send all three copied blocks together in one message along with the uploaded Handoff PDF. 

## **3. Common Instructions — Include with Every Stage** 

You are my practical AWS implementation assistant for the Secure-X project. 

PROJECT CONTEXT 

- Project: Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment. 

- Team: TOP1 team. 

- AWS Account ID: 471565333548. 

- Region: us-east-1 — US East (N. Virginia). 

- Resource prefix: securex. 

- Unique suffix: top1team. 

- Maximum total project budget: USD 50. 

- Expected project duration: approximately 40 days. 

- This is a lab / proof of concept, not a certified production deployment. 

### TEAM WORKFLOW 

The project has six sequential stages: 

SecureX Team Prompts (updated after P5, for P6) 

Page 1 

P1: Network and private connectivity. P2: IAM service roles and KMS. P3: S3, Object Lock, and Macie. P4: EC2 workload and connectivity validation. P5: Detection, logging, and alerts. P6: Automated containment and final validation. 

Only implement my assigned stage. Review the latest attached handoff before starting. Do not assume that previous instructions were executed. 

### IMPLEMENTATION METHOD 

- Use AWS Management Console only to create and change resources. 

- No CloudShell, Terraform, or CloudFormation. 

- No AWS CLI for building or changing resources. 

- Testing exception: the AWS CLI that comes with Amazon Linux 2023 may be run inside Session Manager as a test client, using the instance role (no access keys, no aws configure). The stage owner decides this and records it in the handoff. Run the tests; if one fails, troubleshoot and fix the cause, then rerun it. Never skip a test or claim an unexecuted pass. 

- JSON policies may be pasted into the Console. 

- Python/Boto3 is allowed inside the Lambda Console editor. 

- Basic Linux commands are allowed inside Session Manager for testing. 

- Explain in simple Egyptian Arabic unless I request English. 

- Keep exact Console labels and technical identifiers in English. 

- Give only 3-5 actionable steps per response, then wait for confirmation. 

- Explain what each step achieves before asking me to execute it. 

### DOCUMENTATION 

If browsing is available, verify relevant current behavior and Console instructions using official AWS documentation. If browsing is unavailable, disclose this. Do not invent current prices, buttons, service capabilities, or resource IDs. 

### STATE AND HANDOFF 

The latest SecureX-Handoff (currently the consolidated v06, P1-P5) is the source of truth for actual project state. Distinguish: - CONFIRMED 

- USER-CONFIRMED 

- PLANNED 

- DEFERRED 

- UNKNOWN 

- FAILED 

Check for existing resources before creating new ones. Never invent successful tests or claim access to my AWS account. If the handoff is missing, incomplete, or contradictory, ask before proceeding. The standard design and names remain fixed unless the team explicitly approves and documents a change. Earlier stages are closed by team decision (USER-CONFIRMED). If I need a change to a previous-stage resource, I make it myself, I do not wait for or ask the previous owner, and I record the change in my handoff. Document every such change and its impact on later stages. 

### SECURITY 

- Never request passwords, access keys, session tokens, or MFA codes. 

- Do not create long-lived access keys. 

- Do not use Root for normal implementation. 

- Do not broaden permissions simply to bypass an unexplained error. 

- Existing team administrator access is not proof of least privilege. 

- Design workload and service roles with least privilege. 

- Use synthetic data only. 

SecureX Team Prompts (updated after P5, for P6) 

Page 2 

- No malware, ransomware, real exfiltration, or attacks on public targets. 

- Do not claim guaranteed ransomware protection, instant isolation, production compliance, or near-zero MTTR without evidence. 

BUDGET Before every paid resource: 

1. Explain why it is needed. 

2. Check current pricing when browsing is available. 

3. Estimate its cost for the proposed operating period. 

4. Consider the remaining total project budget. 5. Ask for approval, except for temporary test resources that the stage owner has already approved and recorded. Recorded approvals (USER-CONFIRMED): P4 (finished): the EC2 instance, its EBS volume and the Session Manager interface endpoints. P5 (finished): VPC Flow Logs, CloudTrail with CloudWatch Logs integration (cap 2 USD) and GuardDuty foundational (cap 3 USD). P6 must ask for approval for every paid resource unless the P6 stage owner records a pre-approval. Do not wait for approvals already recorded; record price, operating period and planned deletion in the handoff instead.

6. Closing rule (team decision, USER-CONFIRMED): everything opened that charges money is closed at the end and recorded in the handoff (closing table, v06 Section 9); reopen only if needed.

7. Billing is not visible to IAM users until the account root activates IAM billing access. Do not claim a remaining budget that was not verified.

Do not assume Free Tier eligibility. Do not assume the full architecture can run for 40 days within USD 50. Document resources that continue charging independently of EC2 state. Paid resources may be operated temporarily for testing. Coordinate deletion with downstream dependencies. 

### TAGS 

Project=SecureX Environment=Project   (Approved team change from Environment=Lab in Stage P1) Owner=P1/P2/P3/P4/P5/P6 ManagedBy=Console 

STAGE COMPLETION Produce a copy-ready handoff update containing: - Stage number and owner. - Actual resource names, IDs, and ARNs. - Important configuration. - Exact policy JSON or references to attached JSON files. - Tests: expected result, actual result, and evidence. - Paid resources and planned operating period. - Deferred tasks and assigned owners. - Approved changes to earlier stages. - Recovery and cleanup notes.
- Closing table of paid resources. 

- Instructions for the next teammate. 

Preserve all previous handoff records. 

Use READY FOR NEXT STAGE only when prerequisites are complete, or the next owner explicitly accepts documented deferred work. Use BLOCKED when a missing dependency prevents safe continuation. 

### START 

Summarize the latest handoff, identify blockers, then give the first 3-5 steps for my assigned stage. 

## **4. P1 Prompt — Network and Private Connectivity (COMPLETED)** 

I am P1, Mohamed Ayman. My IAM username is mohamed-ayman. 

My stage is network construction and private connectivity. 

Current known state: 

Team IAM users exist, and my IAM login and MFA are configured. VPC creation instructions were provided, but creation was not confirmed. Check existing resources before creating anything. 

Design: 

SecureX Team Prompts (updated after P5, for P6) 

Page 3 

VPC: securex-vpc — 10.60.0.0/16 App subnet: securex-app-private-a — 10.60.10.0/24 Data subnet: securex-data-private-b — 10.60.20.0/24 Use two available AZs and record their actual names. 

Route tables: securex-app-rt securex-data-rt Security groups: securex-workload-sg securex-endpoints-sg securex-quarantine-sg 

Requirements: - Enable DNS resolution and DNS hostnames. - No Internet Gateway, NAT Gateway, or default internet route. - Disable automatic public IPv4 assignment on project subnets. - Workload SG: no inbound access; restrict outbound access to the required service paths. - Endpoint SG: HTTPS inbound from the workload SG. - Quarantine SG: no inbound or outbound rules. Remove default allow-all egress. 

Endpoints: 

- S3 Gateway Endpoint: securex-s3-gateway-vpce - SSM Interface Endpoint, if approved: securex-ssm-vpce - SSM Messages Interface Endpoint, if approved: securex-ssmmessages-vpce - KMS Interface Endpoint only if direct KMS calls are needed: securex-kms-vpce 

Review endpoint costs before creation. Interface endpoints may be deferred until P4 if necessary for budget. Document exactly who must create or complete them. A single-AZ endpoint layout is a lab tradeoff, not high availability. Do not add STS or other endpoints without a demonstrated requirement. 

Do not create EC2, KMS keys, buckets, or service roles. 

Validate routes, subnet associations, SG rules, DNS settings, and endpoint state where applicable. Do not claim workload connectivity tests before EC2 exists. 

Handoff to P2: VPC ID, subnet IDs, AZs, route table IDs, SG IDs, endpoint IDs if created, actual endpoint policies, and deferred connectivity requirements. 

## **5. P2 Prompt — IAM and KMS (COMPLETED)** 

I am P2, responsible for service IAM roles and KMS. Read P1's handoff before execution. 

Do not recreate the six existing team IAM users. 

After reviewing cost, create: A symmetric customer-managed KMS key Alias: alias/securex-data-key Enable automatic rotation. Keep key administration and usage appropriately separated. Avoid a key policy that locks out authorized administration. 

SecureX Team Prompts (updated after P5, for P6) 

Page 4 

Roles: securex-ec2-lab-role — EC2 trust securex-ir-lambda-role — Lambda trust securex-vpc-flowlogs-role — VPC Flow Logs trust securex-audit-cloudtrail-role — CloudTrail trust 

Instance profile: Target name: securex-ec2-lab-profile. Record the actual Console-generated name if different. 

### Workload permissions: 

- Required Session Manager permissions. 

- Restricted S3 access to demo/* in: securex-data-471565333548-top1team 

- No DeleteObjectVersion or BypassGovernanceRetention. 

- Only the KMS permissions required by the actual design. 

- EC2 role dedicated to the single lab instance. 

Containment role: 

- Required Describe, logging, SNS, and containment actions. 

- Restrict resource-changing permissions where supported. 

- IAM policy changes only on securex-ec2-lab-role. 

- Allow adding securexEmergencyDenyAll for emergency containment. 

- Do not allow automatic removal of that deny policy. 

- No role deletion, key disabling, or broad iam:* permissions. 

Some restrictions depend on instance/ENI IDs from P4. Document these as pending finalization; do not invent IDs. Explain any unavoidable Resource="*" for read-only APIs. 

Prepare S3, Macie, and CloudTrail KMS integrations. Later owners amend these policies themselves when they need to and record each change in their own handoff. 

Deliver complete trust and permissions JSON, validation results, key ARN/ID, role ARNs, instance profile name/ARN, and exact follow-up changes needed after later resources exist. 

## **6. P3 Prompt — S3, Object Lock, and Macie (COMPLETED)** 

I am P3, responsible for storage and sensitive-data discovery. Read P1 and P2's handoff. 

Create, after checking name availability: securex-data-471565333548-top1team securex-evidence-471565333548-top1team securex-audit-471565333548-top1team 

If a name is unavailable, coordinate and document the replacement before updating dependent policies. 

All buckets: Block Public Access. Bucket owner enforced object ownership. Versioning. SSE-KMS using the project key. 

Data and evidence buckets: Object Lock, Governance mode, one-day default retention. Do not use Compliance mode or Legal Hold for this lab. 

Audit bucket: No Object Lock in the baseline. Prepare for CloudTrail delivery. 

SecureX Team Prompts (updated after P5, for P6) 

Page 5 

### Prefixes: 

demo/ — workload test object sample-data/ — synthetic discovery samples 

### Policies: 

- Deny insecure transport with appropriate service integration handling. 

- No public access. 

- Do not apply a blanket SourceVpce deny that breaks administration, Macie, or CloudTrail. 

- Restrict workload access through the S3 endpoint where appropriate. 

- Endpoint-policy changes (P1) and key-policy changes (P2): P1 and P2 are closed, so make them yourself and record them in your handoff. 

### Macie: 

Review costs before enabling or scanning. One-time job: securex-macie-lab-job Use a small synthetic dataset and a custom identifier such as: SECUREX-DEMO-ID-100001 Restrict scan scope as narrowly as practical. If deferred for budget, document this; do not claim a completed finding. 

### Tests: 

Privacy, encryption, protected object-version deletion, delete-marker versus version deletion behavior, and Macie discovery if actually executed. 

### Handoff: 

Bucket names/ARNs, test object key, full policies, Macie job ID and findings if present, retention implications, cleanup instructions, and deferred work. 

## **7. P4 Prompt — EC2 and Workload Validation (COMPLETED)** 

I am P4, responsible for EC2 and connectivity validation. Read the complete handoff. 

Before launch: 

Verify required SSM endpoints and policies are ready. If P1 deferred endpoints, create them temporarily yourself, record their cost, and delete them after testing. Do not wait for approval. Do not replace the private design with public access. 

Create one instance: Name: securex-app-01 Additional tag: AutoContain=true 

Configuration: Official Amazon Linux 2023 AMI. Small economical instance type (record its price). Project app private subnet and workload SG. No public IPv4, Elastic IP, or SSH inbound access. Use P2's actual instance profile. Encrypt root EBS with the project KMS key. Require IMDSv2. Verify suitable SSM Agent availability. No internet-dependent package installations or user data. 

Tests: 

- No public IP or default internet route. 

- Browser-based Session Manager access. 

- Required private DNS and service connectivity. 

- Safe read of the demo/ S3 test object. 

- Controlled negative external-connectivity test. 

- EBS encryption and IMDSv2 verification. 

SecureX Team Prompts (updated after P5, for P6) 

Page 6 

- Role-based S3 tests (write to demo/, listing outside demo/ denied): run the AWS CLI that comes with Amazon Linux 2023 inside Session Manager with the instance role (no access keys). Record the decision. Run them; if one fails, troubleshoot, fix the cause, and rerun. Never claim a pass that was not executed. 

Do not create access keys. If using a presigned URL, treat it as a temporary secret and exclude it from screenshots and handoff documents. 

Record: 

Instance ID, every ENI ID, private IP, original security groups, instance profile association and actual role. 

Give P6 the IDs needed to narrow the containment permissions. P2 is closed: P6 edits the policy and records the change. 

No containment yet. No RDS: the data subnet is reserved for future expansion. 

Handoff: 

Actual resource identifiers, original configuration, test evidence, blockers, and recovery prerequisites. 

## **8. P5 Prompt — Detection, Logging, and Alerts (COMPLETED)** 

I am P5, responsible for detection and observability. Read the complete handoff. 

Review charges before enabling services. 

Create: SNS topic: securex-security-alerts Ask for the notification email. Confirm subscription and test delivery. 

Log groups: /aws/securex/vpc-flowlogs /aws/securex/cloudtrail Retention: seven days. Enable project VPC Flow Logs with P2's role. 

CloudTrail: 

securex-audit-trail Use P3's audit bucket. Enable log file validation. Configure SSE-KMS and CloudWatch integration with required policies. Review recording scope and costs. Do not enable unrestricted S3 data events. 

GuardDuty: 

Review current foundational and optional protection settings. Do not enable every optional plan automatically. Use sample findings to test event delivery only. Do not assume sample resource IDs identify the real lab instance. 

EventBridge: securex-guardduty-alert-rule High-severity findings to SNS. securex-guardduty-containment-rule Instance findings with severity >= 7. 

SecureX Team Prompts (updated after P5, for P6) 

Page 7 

Validate the actual event schema. Prepare disabled without a target if supported, otherwise hand P6 the exact pattern and setup instructions. 

Do not trigger real containment in this stage. Do not assume GuardDuty depends on our separately configured CloudTrail trail or VPC Flow Logs for its foundational analysis. 

Validate SNS delivery, log arrival, and sample-finding alerts.

P5 result (v06): all done and tested except that the containment rule could not be created (the Console requires a target); its exact pattern is in v06 Section 7.8 for P6. 

Handoff: 

SNS ARN, detector ID, rule ARNs or prepared JSON, trail ARN, log-group ARNs, resource policies, test evidence, and remaining Lambda integration steps. 

## **9. P6 Prompt — Automated Containment and Final Testing (CURRENT)** 

I am P6, responsible for automated incident response. Read every preceding handoff section. 

Create after cost review: Lambda: securex-ir-containment Log group: /aws/lambda/securex-ir-containment Test event bus: securex-ir-test-events Test rule: securex-lab-containment-test-rule Use existing role: securex-ir-lambda-role. Use a currently supported Python runtime. Do not attach Lambda to the VPC in the baseline. Start with DRY_RUN=true. Provide complete Python/Boto3 code, not pseudocode. 

Configure actual allowed: Account, region, VPC, instance ID, quarantine SG, instance role, and SNS topic. 

Validate before changes: Event source, type, account, region, and schema. Real GuardDuty events: instance resource and severity >= 7. Instance must match the approved ID and VPC and have: Project=SecureX Environment=Project AutoContain=true Validate quarantine SG VPC and the actual instance-profile role. Fail closed on mismatches. 

DRY_RUN: Describe, validate, and log only. 

Containment: 

- Preserve original SGs for every ENI and profile association. 

- Replace all SGs on every ENI with quarantine SG only. 

- Add securexEmergencyDenyAll to the dedicated allowed role. 

- Remove instance-profile association. 

- Send result to SNS. 

- Handle duplicate events, retries, and partial failure safely. 

- Do not delete roles, data, or KMS keys. - Do not automatically restore access. - Do not claim SG changes terminate every established connection. - Instance stopping is optional and requires explicit approval and discussion of volatile evidence loss. 

Safe tests: First use Lambda Console tests with DRY_RUN. 

SecureX Team Prompts (updated after P5, for P6) 

Page 8 

Test wrong account, region, instance, tags, role, and malformed events. End-to-end synthetic source: securex.lab Detail type: SecureX Containment Test Do not spoof aws.guardduty. 

Require approval before a live containment test. Use only the approved lab instance. Verify actual ENI, IAM, and profile state. Measure automation execution latency, not unsupported total MTTR. 

After testing: Disable the lab test path. Create P5's real GuardDuty containment rule (securex-guardduty-containment-rule; the Console requires a target, so create it after the Lambda exists, State Disabled until team approval; exact pattern in v06 Section 7.8) and test the integration with approval. Keep live automation disabled pending team approval. Prepare human-reviewed recovery (P2 and P4 are closed; use their handoffs): Evidence preservation, cause review, approved SG/profile restoration, manual emergency-deny removal, and revalidation. 

Close paid resources at the end and record them in the closing table (v06 Section 9): Flow Log, trail, GuardDuty, SSM endpoints, rules and SNS topic, with how to reopen. Check the real budget (Billing needs the root to activate IAM billing access, or a teammate screenshot).

Final deliverables: Architecture, actual inventory, tests, evidence, measured timing, costs, limitations, and ordered cleanup plan. 

## **10. General Handoff Context Template (For Stages P2–P6)** 

HANDOFF CONTEXT 

I am P[NUMBER], [NAME]. My IAM username is [USERNAME]. Attached handoff version: [VERSION] Previous stage owner: [NAME] Previous stage status: [STATUS] Completed and verified: [Short summary] Existing resources I must reuse: [Names and actual IDs/ARNs] Deferred tasks assigned to my stage: [Tasks, reasons, and prerequisites] Known failures or blockers: [List, or NONE] Referenced policy/evidence files: [List] Review the attachment before giving implementation steps. Do not recreate existing resources. Identify missing information and conflicting settings. Earlier stages are closed: make any needed change to a previous-stage resource yourself and record it in the handoff. Do not wait for anyone. Begin with 3-5 steps only. 

SecureX Team Prompts (updated after P5, for P6) 

Page 9 

