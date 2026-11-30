# Architecture Documentation – AWS Multi-Account Landing Zone

## 1. Executive Summary
This enterprise AWS Landing Zone establishes a multi-account, highly secure, compliant foundation following AWS Well-Architected and Cloud Adoption Framework (CAF) best practices.

It isolates governance, audit logging, security operations, shared network transit, and business workloads into dedicated AWS accounts and Organizational Units (OUs).

---

## 2. Multi-Account Structure & OU Hierarchy

```text
                               ┌─────────────────────────────┐
                               │       AWS ORGANIZATION      │
                               │      Management Account     │
                               └──────────────┬──────────────┘
                                              │
               ┌──────────────────────────────┼──────────────────────────────┐
               │                              │                              │
               ▼                              ▼                              ▼
    ┌────────────────────┐         ┌────────────────────┐         ┌────────────────────┐
    │    Security OU     │         │ Infrastructure OU  │         │    Workloads OU    │
    ├────────────────────┤         ├────────────────────┤         ├────────────────────┤
    │ 1. Log Archive     │         │ 1. Shared Services │         │ 1. Production      │
    │ 2. Security Tooling│         │ 2. Network Hub     │         │ 2. Staging         │
    │    (GuardDuty/     │         │    (Transit Gateway│         │ 3. Development     │
    │     SecurityHub)   │         │     & Inspection)  │         │                    │
    └────────────────────┘         └────────────────────┘         └────────────────────┘
```

---

## 3. Core Pillars & Capabilities

### 🛡️ 1. Preventive Guardrails (Service Control Policies - SCPs)
- **Deny Disabling Security Tooling**: Blocks any member account administrator or compromised root from disabling CloudTrail, Config, or GuardDuty.
- **Deny Leaving Organization**: Prevents rogue accounts from removing themselves from organizational oversight.
- **Region Restriction**: Enforces API calls exclusively to approved regions (`ap-southeast-1` Singapore and `us-east-1` for global IAM/CloudFront STS).

### 🔍 2. Detective Guardrails & Compliance
- **AWS Config**: Continuously evaluates resources against CIS AWS Foundations benchmarks.
- **AWS GuardDuty**: Intelligent threat detection monitoring VPC Flow Logs, DNS logs, and Kubernetes/EBS malware findings.
- **AWS Security Hub**: Centralized posture management aggregating findings into standard AWS Security Finding Format (ASFF).

### 🗄️ 3. Immutable Log Archive
- Centralized S3 Bucket in Log Archive account.
- Multi-Region Organizational CloudTrail logging all read/write management events.
- Customer-Managed KMS Key with automated 365-day rotation.
- S3 Bucket Public Access Block & SSL/TLS `aws:SecureTransport` enforcement.

### 🌐 4. Central Network Hub (Shared Services)
- Central **AWS Transit Gateway (TGW)**.
- Cross-account VPC peering and transit via AWS Resource Access Manager (RAM).
