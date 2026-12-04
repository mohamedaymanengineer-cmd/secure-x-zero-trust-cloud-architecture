# **Stage P6 Task Sheet: Automated Containment and Final Validation** 

Secure-X (TOP1 team) | AWS account 471565333548 | us-east-1 | Built from the P5 handoff (Consolidated v06) and the P6 stage prompt | 2026-11-21 

Owner: P6 [NAME] | IAM user: [USERNAME] | Previous stage: P5, Youssef (READY FOR NEXT STAGE, with documented deferred work) 

## **1. What P6 receives from P1 to P5** 

|**Item**|**Value / state**|
|---|---|
|Network (P1)|VPC securex-vpc vpc-07c8cce40b4f09fcc (10.60.0.0/16, no IGW, no NAT). App subnet subnet-02c5eb0d5e99f95d3 (us-east-1a). Data subnet subnet-0d02b1a95201a05a4 (reserved). Route tables rtb-0e7d52f3d6dbbaf8e (app), rtb-01040956554cb519b (data).|
|Security groups (P1)|securex-workload-sg sg-0ebe6569562c0ec93; securex-endpoints-sg sg-0af5506348f7b03e2; securex-quarantine-sg sg-00b87fbe2fbe9501c (empty, for P6).|
|Workload (P4)|securex-app-01 i-07186296bb6722f1e, t3.micro, ENI eni-065813b17cc729f31, private IP 10.60.10.59, volume vol-0405c380c4b931648. Tags Project=SecureX, Environment=Project, Owner=P4, ManagedBy=Console, AutoContain=true. State: STOPPED. Profile securex-ec2-lab-role. P5 started it once (about 9 minutes, 2026-11-20) and stopped it again; nothing changed.|
|Profile association ID|NOT RECORDED. Read it at run time with DescribeIamInstanceProfileAssociations (allowed in the policy).|
|Containment role (P2)|securex-ir-lambda-role with inline securex-ir-containment-policy (5 statements, P2 v03.1 Section 4.2). Not changed by P5. Resource "*" still on ModifyNetworkInterfaceAttribute and DisassociateIamInstanceProfile: you narrow it.|
|SNS (P5)|arn:aws:sns:us-east-1:471565333548:securex-security-alerts. Email subscription Confirmed. Access policy allows events.amazonaws.com to publish (no Condition, by AWS design).|
|GuardDuty (P5)|Detector 7ad0f9eac689c5327bb65de5f0cf591f, foundational only. 479 [SAMPLE] findings exist: do not generate more.|
|Alert rule (P5)|securex-guardduty-alert-rule, default bus, Enabled, severity >= 7 to SNS. Tested with a sample finding (email received).|
|Containment rule|NOT created (Console requires a target). You create securex-guardduty-containment-rule. Exact pattern in Section 3.|
|Logging (P5)|Flow Log fl-08004b79784c17f86 (Active, /aws/securex/vpc-flowlogs); trail securex-audit-trail (logging, SSE-KMS, CloudWatch /aws/securex/cloudtrail). Retention 7 days.|
|SSM endpoints (P4)|vpce-0d72bd76097f7176b (ssm) and vpce-0ffa942b38f9dac6d (ssmmessages) EXIST (about 0.02 USD/hr together, about 2.4 USD so far, estimate). Keep-or-delete NOT DECIDED. No STS, EC2 or KMS endpoint exists.|
|Project KMS key (P2)|alias/securex-data-key, arn:aws:kms:us-east-1:471565333548:key/2a0d76fd-b87f-4cac-81e2-7c273436d6c9. Key policy 5 statements; AllowCloudTrailEncryptLogs SourceArn now = the real trail.|
|Buckets (P3)|Data and evidence: Object Lock Governance 1 day. Audit: now holds CloudTrail files; policy has 3 statements.|
|Fixed names (P6)|Lambda securex-ir-containment. Log group /aws/lambda/securex-ir-containment. Test bus securex-ir-test-events. Test rule securex-lab-containment-test-rule. Rule securex-guardduty-containment-rule. Role securex-ir-lambda-role.|
|Tags for everything|Project=SecureX, Environment=Project, Owner=P6, ManagedBy=Console.|

P1 to P5 are closed by team decision. If you need a change to any earlier-stage resource, make it yourself and record it in your handoff. Do not wait for anyone and do not ask another owner. 

## **2. Before you start** 

• Read the Consolidated Handoff v06 and the P2 handoff v03.1 with its errata after P4 and P5. The open items assigned to P6 (v06 Section 8) are yours. 

• Check that the resources above exist before creating anything. Do not recreate them. 

• Cost: P6 has NO pre-approved paid resources. Before the Lambda, extra logs, restarting the instance, recreating endpoints or anything else that costs money: explain why, check the current price, estimate it for the operating period, consider the remaining budget and ask for approval. Record price, operating period and planned deletion. 

• Budget: the real remaining budget is UNKNOWN. IAM users get "You need permissions" in Billing. The account root must activate "IAM user and role access to Billing information" once, or a teammate with access sends a Bills screenshot. Do not quote 48.50 USD as fact. 

• Console only. No access keys, no CLI for building. Python/Boto3 only in the Lambda Console editor. Synthetic data only. Do not use the account root for implementation (the one-time Billing activation is the exception and belongs to the root holder). Do not broaden permissions only to bypass an unexplained error. 

Secure-X Zero-Trust Cloud Architecture - Stage P6 Task Sheet 

Page 1 

## **3. Tasks, in order** 

|**Phase**|**Tasks**|
|---|---|
|A: Review|Review v06 Sections 6 to 10. Check the existing resources. Decide with the team whether the SSM endpoints, Flow Log, trail and GuardDuty must stay on during P6 (they charge). Run the Billing check if possible.|
|B: Policy narrowing|Edit the inline securex-ir-containment-policy on securex-ir-lambda-role: narrow ModifyNetworkInterfaceAttribute and DisassociateIamInstanceProfile to the real ENI/instance ARNs (instance i-07186296bb6722f1e, ENI eni-065813b17cc729f31; include the quarantine SG sg-00b87fbe2fbe9501c as a resource for ModifyNetworkInterfaceAttribute; check the IAM docs for supported resource types). Keep iam:PutRolePolicy on securex-ec2-lab-role only. Record the change. Optional: permissions boundary on securex-ec2-lab-role.|
|C: Lambda|After the cost review, create Lambda securex-ir-containment with role securex-ir-lambda-role, a currently supported Python runtime, not attached to the VPC, log group /aws/lambda/securex-ir-containment, environment DRY_RUN=true plus allowed account, region, VPC, instance ID, quarantine SG, role and topic. Provide full Python/Boto3 code. Validate before changes (source, detail-type, account, region, schema, resource type Instance, severity >= 7, approved instance and VPC, tags, quarantine SG VPC, actual profile role). Fail closed. Treat events with detail.service.additionalInfo.sample = true as non-actionable. Real instance data is in detail.resource.instanceDetails (tags are an array of key/value objects; the top-level resources array is empty). Confirm that the Lambda can publish to the SNS topic (topic policy plus role policy) and record it.|
|D: Safe tests|Lambda Console tests with DRY_RUN=true: valid event, wrong account, wrong region, wrong instance, wrong tags, wrong role, malformed event, sample event. Then the end-to-end test path: test bus securex-ir-test-events, rule securex-lab-containment-test-rule, source securex.lab, detail type SecureX Containment Test. Do not spoof aws.guardduty.|
|E: GuardDuty rule|Create securex-guardduty-containment-rule on the default bus with the pattern below, target = the Lambda, tags, State Disabled until the team approves live automation. Never generate more GuardDuty sample findings unless the team approves (479 already exist).|
|F: Live test (approval required)|Only with explicit team approval and only on securex-app-01: start the instance (record cost), record original SGs and profile association, run the live containment test, verify ENI security groups, emergency deny policy, profile removal and the SNS message, measure the Lambda execution latency (not total MTTR), then recover by human review and stop the instance.|
|G: Close and document|Disable the test path. Keep live automation disabled. Close paid resources using the closing table (v06 Section 9). Write the final handoff: architecture, inventory, tests, evidence, timing, costs, limitations and the ordered cleanup plan.|

Containment rule pattern (tested in the EventBridge Sandbox, matched): 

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

The EventBridge Console requires a target when creating a rule, so create it after the Lambda exists. Do not enable it until the team approves. 

## **4. Tests to run and record** 

|**Test**|**Expected result**|**Evidence to attach**|
|---|---|---|
|Policy narrowing|Resource-changing actions restricted to the real ENI/instance (and quarantine SG)|Policy JSON before and after|
|Lambda DRY_RUN valid event|Validates, logs the planned actions, changes nothing|Log output; unchanged instance details|
|Negative events|Wrong account, region, instance, tags, role, malformed and sample events are refused (fail closed)|Log output for each|
|SNS from Lambda|Message arrives by email|Email screenshot (no secrets)|
|End-to-end synthetic path|securex.lab event reaches the Lambda in DRY_RUN|Rule metrics and log|
|GuardDuty containment rule|Rule exists with the pattern above, target the Lambda, Disabled|Rule JSON|
|Live containment (only with approval)|ENI security groups = quarantine SG only; securexEmergencyDenyAll added; profile association removed; SNS sent; originals preserved|Before/after ENI, IAM and profile screenshots; latency|
|Recovery|Human-reviewed restoration works and the emergency deny is removed manually|Screenshots|
|Object Lock refusal (open from P3)|Version delete refused for a user without s3:BypassGovernanceRetention|Screenshot|

Never claim a pass that was not executed. If a test fails, troubleshoot, fix the cause without broadening permissions, and rerun it. Do not claim that security group changes terminate every established connection. 

## **5. Cost and cleanup notes** 

- Document every paid resource, its operating period and its planned deletion: Lambda and logs, any instance run time, any endpoint recreated. 

- Resources still charging from earlier stages: the two SSM interface endpoints (about 0.02 USD/hr together), the EBS volume of the stopped instance, the KMS key, VPC Flow Log, CloudTrail with CloudWatch ingestion, GuardDuty (free trial until about 2026-12-19, estimate), Macie after about 2026-12-12. 

- Closing rule (team decision): everything opened that charges money is closed at the end and recorded; reopen only if needed. See the closing table in v06 Section 9. 

- Cleanup order for the whole project (v06 Section 9): Lambda and EventBridge rules, EC2 and interface endpoints, trail and Flow Logs, buckets, key (7-30 day wait), roles, then network. The trail and Flow Logs must be deleted before the key is scheduled for deletion. 

Secure-X Zero-Trust Cloud Architecture - Stage P6 Task Sheet 

Page 2 

- Objects in the data bucket are locked for 1 day. demo/p4-write-test.txt is no longer locked (lock ended about 2026-11-17 15:14 UTC) and still needs cleanup. 

## **6. What P6 must hand off (final)** 

- Actual resource identifiers: Lambda ARN, log group, rule ARNs, test bus and rule, role changes. 

- Policy changes and every change to an earlier-stage resource with its effect. 

- Test results with expected result, actual result and evidence, using PASSED / FAILED / NOT RUN. 

- Measured automation timing, costs, limitations (no guaranteed isolation of established connections, lab only), blockers and recovery prerequisites. 

- Human-reviewed recovery procedure and the ordered cleanup plan, with the closing table filled in. 

- Mark the record READY FOR NEXT STAGE or final only when prerequisites are complete or the team accepts the documented deferred work. Preserve all previous handoff records. 

Secure-X Zero-Trust Cloud Architecture - Stage P6 Task Sheet 

Page 3 
