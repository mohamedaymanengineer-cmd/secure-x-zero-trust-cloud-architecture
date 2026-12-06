# Secure-X Stage P1 Handoff — Network & Private Connectivity

| Field | Value |
|-------|-------|
| **Project** | Secure-X — Zero-Trust Cloud Architecture and Automated Threat Containment (TOP1 Team) |
| **Stage** | P1 — Network & Private Connectivity |
| **Owner** | Mohamed Ayman (IAM Username: `mohamed-ayman`) |
| **AWS Account / Region** | `471565333548` / `us-east-1` (US East — N. Virginia) |
| **Mandatory Tags** | `Project=SecureX`, `Environment=Project`, `Owner=P1`, `ManagedBy=Console` |
| **Status** | **COMPLETED — VERIFIED IN CONSOLE** |

---

## 1. Stage Scope & Architecture Role
Stage P1 establishes a **100% private, zero-trust Multi-AZ VPC** (`10.60.0.0/16`) with zero Internet Gateway (IGW), zero NAT Gateway, and zero public IPv4 assignment. All workload-to-AWS service communication flows exclusively over private AWS VPC Endpoints (S3 Gateway Endpoint and SSM PrivateLink Interface Endpoints).

---

## 2. Network & Subnets Inventory

### 2.1 Virtual Private Cloud (VPC)
| Resource Name | VPC ID | CIDR | DNS Resolution | DNS Hostnames | Internet / NAT Gateway |
|---------------|--------|------|----------------|---------------|------------------------|
| `securex-vpc` | `vpc-07c8cce40b4f09fcc` | `10.60.0.0/16` | Enabled | Enabled | None (Strictly Isolated) |

### 2.2 Private Subnets (Multi-AZ)
| Subnet Name | Subnet ID | CIDR | Availability Zone | Auto-Assign Public IPv4 | Route Table |
|-------------|-----------|------|-------------------|------------------------|-------------|
| `securex-app-private-a` | `subnet-02c5eb0d5e99f95d3` | `10.60.10.0/24` | `us-east-1a` (`use1-az1`) | Disabled | `rtb-0e7d52f3d6dbbaf80` (`securex-app-rt`) |
| `securex-app-private-b` | `subnet-0f4fb2f3e8a6b7878` | `10.60.11.0/24` | `us-east-1b` (`use1-az2`) | Disabled | `rtb-0e7d52f3d6dbbaf80` (`securex-app-rt`) |
| `securex-data-private-b` | `subnet-0d02b1a95201a05a4` | `10.60.20.0/24` | `us-east-1b` (`use1-az2`) | Disabled | `rtb-01040956554cb519b` (`securex-data-rt`) |

### 2.3 Route Tables
| Route Table Name | Route Table ID | Associated Subnets | Active Routes |
|------------------|----------------|--------------------|---------------|
| `securex-app-rt` | `rtb-0e7d52f3d6dbbaf80` | `subnet-02c5eb0d5e99f95d3`, `subnet-0f4fb2f3e8a6b7878` | `10.60.0.0/16 -> local`<br>`pl-63a5400a -> vpce-02d057aac2583f6a4` |
| `securex-data-rt` | `rtb-01040956554cb519b` | `subnet-0d02b1a95201a05a4` | `10.60.0.0/16 -> local`<br>`pl-63a5400a -> vpce-02d057aac2583f6a4` |

---

## 3. Security Groups & Private VPC Endpoints

### 3.1 Security Groups (Least-Privilege & Quarantine)
| Security Group Name | Group ID | Inbound Rules | Outbound Rules |
|---------------------|----------|---------------|----------------|
| `securex-alb-sg` | `sg-0629202a82c84d404` | TCP `80` from `10.60.0.0/16` and `sg-0ebe6569562c0ec93` | TCP `8000` to `sg-0ebe6569562c0ec93` (`securex-workload-sg`) |
| `securex-workload-sg` | `sg-0ebe6569562c0ec93` | TCP `8000` from `sg-0629202a82c84d404` (`securex-alb-sg`) | TCP `443` to `sg-0af5506348f7b03e2` & S3 Prefix List `pl-63a5400a`; TCP `80` to `sg-0629202a82c84d404` |
| `securex-endpoints-sg` | `sg-0af5506348f7b03e2` | TCP `443` from `sg-0ebe6569562c0ec93` (`securex-workload-sg`) | None (All default egress removed) |
| `securex-quarantine-sg` | `sg-00b87fbe2fbe9501c` | None (0 rules) | None (0 rules — complete isolation) |

### 3.2 VPC Endpoints (Private Connectivity)
| Endpoint Name | Endpoint ID | Type / Service | Placement / Attachment | Configuration |
|---------------|-------------|----------------|------------------------|---------------|
| `securex-s3-gateway-vpce` | `vpce-02d057aac2583f6a4` | Gateway (`com.amazonaws.us-east-1.s3`, Prefix List `pl-63a5400a`) | Attached to `rtb-0e7d52f3d6dbbaf80` & `rtb-01040956554cb519b` | Custom least-privilege Endpoint Policy (Section 4) |
| `securex-ssm-vpce` | `vpce-0d72bd76097f7176b` | Interface (`com.amazonaws.us-east-1.ssm`) | Subnet `subnet-02c5eb0d5e99f95d3` (`us-east-1a`), SG `sg-0af5506348f7b03e2` | Private DNS Enabled, Full Access Policy |
| `securex-ssmmessages-vpce` | `vpce-0ffa942b38f9dac6d` | Interface (`com.amazonaws.us-east-1.ssmmessages`) | Subnet `subnet-02c5eb0d5e99f95d3` (`us-east-1a`), SG `sg-0af5506348f7b03e2` | Private DNS Enabled, Full Access Policy |

---

## 4. Custom S3 Gateway VPC Endpoint Policy (`vpce-02d057aac2583f6a4`)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AllowReadAllObjectsInSecureXDataBucket",
      "Effect": "Allow",
      "Principal": "*",
      "Action": [
        "s3:GetObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::securex-data-471565333548-top1team",
        "arn:aws:s3:::securex-data-471565333548-top1team/*"
      ]
    },
    {
      "Sid": "AllowScopedWriteOnlyToDemoPrefix",
      "Effect": "Allow",
      "Principal": "*",
      "Action": [
        "s3:PutObject"
      ],
      "Resource": "arn:aws:s3:::securex-data-471565333548-top1team/demo/*"
    }
  ]
}
```

---

## 5. Verification & CloudFormation YAML Mapping
- **Validation:** DNS resolution, zero public IPv4, explicit route associations, S3 Gateway prefix list `pl-63a5400a`, SG least-privilege rules, and SSM PrivateLink connectivity all **PASSED**.
- **Cost:** SSM Interface Endpoints (`vpce-0d72bd76097f7176b`, `vpce-0ffa942b38f9dac6d`) cost ~$0.01/hr each; VPC, Subnets, Route Tables, SGs, and S3 Gateway Endpoint are **$0.00/hr**.

| Logical ID | CloudFormation Resource Type | Key Properties / Dependencies |
|------------|------------------------------|-------------------------------|
| `SecureXVPC` | `AWS::EC2::VPC` | `CidrBlock: 10.60.0.0/16`, `EnableDnsSupport: true`, `EnableDnsHostnames: true` |
| `AppPrivateSubnetA` / `AppPrivateSubnetB` / `DataPrivateSubnetB` | `AWS::EC2::Subnet` | `10.60.10.0/24` (`us-east-1a`), `10.60.11.0/24` (`us-east-1b`), `10.60.20.0/24` (`us-east-1b`), `MapPublicIpOnLaunch: false` |
| `AppRouteTable` / `DataRouteTable` | `AWS::EC2::RouteTable` + `SubnetRouteTableAssociation` | Explicit associations for all 3 private subnets |
| `ALBSecurityGroup` / `WorkloadSecurityGroup` / `EndpointsSecurityGroup` / `QuarantineSecurityGroup` | `AWS::EC2::SecurityGroup` | Least-privilege SG-to-SG rules + empty `QuarantineSecurityGroup` |
| `S3GatewayEndpoint` | `AWS::EC2::VPCEndpoint` | `VpcEndpointType: Gateway`, `ServiceName: com.amazonaws.us-east-1.s3`, custom `PolicyDocument` |
| `SSMInterfaceEndpoint` / `SSMMessagesInterfaceEndpoint` | `AWS::EC2::VPCEndpoint` | `VpcEndpointType: Interface`, `PrivateDnsEnabled: true`, `SubnetIds: [!Ref AppPrivateSubnetA]` |

---

## 6. Architectural Design Rationale (Why Mohamed Built It This Way)
- **Zero-Trust Isolation (No IGW / No NAT Gateway):** Removing all public gateways eliminates inbound internet attack surfaces, prevents compromised instances from exfiltrating data to external C2 servers, and saves ~$32/month in NAT Gateway charges.
- **Multi-AZ High Availability & Tier Segregation:** Splitting the application tier across `us-east-1a` (`10.60.10.0/24`) and `us-east-1b` (`10.60.11.0/24`) enables the Internal ALB and Auto Scaling Group to survive an Availability Zone outage, while `securex-data-private-b` (`10.60.20.0/24`) isolates future data-tier routing via `rtb-01040956554cb519b`.
- **Two-Hop Internal Traffic & Micro-Segmentation:**
  1. Admin traffic enters privately via **AWS SSM Port Forwarding** over PrivateLink (`securex-endpoints-sg`, which has **0 outbound rules** because AWS Security Groups are stateful and automatically allow return responses).
  2. The relay EC2 (`securex-workload-sg`) forwards requests internally on **TCP `80`** to `securex-alb-sg`, which then load-balances traffic on **TCP `8000`** back to healthy EC2 targets.
  3. Upon compromise, Lambda swaps the instance ENI to `securex-quarantine-sg` (**0 inbound, 0 outbound**), severing all network packets immediately.
- **Defense-in-Depth on S3 Gateway Endpoint (`vpce-02d057aac2583f6a4`):** Even if an IAM role were ever misconfigured, the VPC Endpoint policy independently blocks writes outside `securex-data-471565333548-top1team/demo/*` while permitting bucket-wide reads so the web app can render root UI assets (`securex-banner.png`).

## 7. Step-by-Step Execution Summary (What Mohamed Configured)
1. Created `securex-vpc` (`10.60.0.0/16`) with DNS Resolution and DNS Hostnames enabled (mandatory for PrivateLink DNS resolution).
2. Provisioned 3 private subnets across 2 AZs (`us-east-1a` and `us-east-1b`) with auto-assign public IPv4 explicitly disabled.
3. Created custom route tables (`securex-app-rt` and `securex-data-rt`) and explicitly associated each subnet so nothing relies on the default main route table.
4. Built 4 Security Groups (`securex-alb-sg`, `securex-workload-sg`, `securex-endpoints-sg`, `securex-quarantine-sg`) using Security-Group-to-Security-Group references instead of broad CIDR ranges.
5. Deployed the S3 Gateway VPC Endpoint (`vpce-02d057aac2583f6a4`), attached it to both route tables (`pl-63a5400a`), and applied the least-privilege JSON endpoint policy.
6. Deployed PrivateLink Interface Endpoints for `ssm` (`vpce-0d72bd76097f7176b`) and `ssmmessages` (`vpce-0ffa942b38f9dac6d`) with Private DNS enabled inside `securex-app-private-a`.
