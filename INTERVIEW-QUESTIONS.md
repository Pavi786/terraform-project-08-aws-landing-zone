# DevOps & Cloud Architect Interview Questions – AWS Landing Zone (Project 08)

### Q1: What is an AWS Landing Zone, and why not just use a single AWS account with separate VPCs?
**Answer**: An AWS Landing Zone provides multi-account baseline architecture configured for identity, security, networking, and governance. A single-account multi-VPC approach has critical limitations:
1. **Shared Service Quotas**: API rate limits and service quotas (e.g., IAM roles, VPC limits) are shared across all environments.
2. **Blast Radius**: A security breach or compromised administrative credential compromises the entire enterprise.
3. **Billing Transparency**: Multi-account setups allow granular cost allocation per business unit.
4. **IAM Boundary**: AWS Account boundaries represent the highest security perimeter; SCPs cannot enforce boundaries between VPCs inside the same account.

---

### Q2: How do Service Control Policies (SCPs) work, and can an SCP grant permissions?
**Answer**: 
- SCPs are JSON access policies that set the **maximum available permissions** for actions in an AWS Organization.
- **SCPs NEVER grant permissions**: They only act as a guardrail / filter.
- For an IAM principal to perform an action, it must be **explicitly allowed by IAM policies AND NOT explicitly denied by any SCP** applied to the account or its parent OUs.
- SCPs affect all users and roles in member accounts, including the member account's root user. They do NOT affect the Organization Management (Root) account.

---

### Q3: What is the purpose of the Log Archive account vs. the Security Tooling account?
**Answer**:
- **Log Archive Account**: Serves as a write-once, read-only immutable repository for all audit logs (CloudTrail, Config, VPC Flow Logs). Strict S3 bucket policies prevent deletion or tampering even by senior security staff.
- **Security Tooling Account**: Serves as the delegated administrator for active monitoring and remediation services (Amazon GuardDuty, AWS Security Hub, Amazon Detective, and AWS IAM Access Analyzer).

---

### Q4: How do you handle cross-account networking in an AWS Landing Zone?
**Answer**:
- Centralize networking in the Network / Infrastructure account using **AWS Transit Gateway (TGW)**.
- Share the TGW to the entire AWS Organization or specific OUs using **AWS Resource Access Manager (RAM)**.
- Member accounts attach their VPCs to the shared TGW, and TGW Route Tables enforce segmentation (e.g., Dev VPCs cannot reach Prod VPCs).

---

### Q5: What is the difference between AWS Control Tower and a Custom Terraform Landing Zone?
**Answer**:
- **AWS Control Tower**: An AWS-managed service built on top of Organizations and CloudFormation that provisions a standard Landing Zone with predefined guardrails.
- **Terraform Landing Zone**: Completely customized, multi-cloud compatible Infrastructure as Code. Offers complete flexibility over module design, GitOps CI/CD pipelines, custom SCPs, and avoids CloudFormation drift issues.
