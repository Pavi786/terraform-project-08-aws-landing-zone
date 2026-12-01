# Project 08 – Production-Grade AWS Landing Zone Using Terraform

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5.0-623CE4?logo=terraform&logoColor=white)](https://www.terraform.io)
[![AWS Provider](https://img.shields.io/badge/AWS-Provider%205.x-FF9900?logo=amazon-aws&logoColor=white)](https://registry.terraform.io/providers/hashicorp/aws/latest)
[![Framework](https://img.shields.io/badge/Architecture-AWS%20Well--Architected%20Landing%20Zone-232F3E?logo=amazon-aws&logoColor=white)](https://aws.amazon.com/solutions/implementations/aws-landing-zone/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> Complete, modular, enterprise-ready **AWS Multi-Account Landing Zone** built using Terraform. Designed for DevOps Engineers, Senior Cloud Engineers, and Platform Architects preparing for enterprise implementations and technical leadership reviews.

---

## 🏛️ Architecture Overview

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

## 🚀 Key Modules & Capabilities

1. **AWS Organizations & OUs**: Security, Infrastructure, Workloads, and Sandbox OU isolation.
2. **Preventive SCP Guardrails**:
   - `ALZ-Deny-Leaving-Organization`
   - `ALZ-Deny-Disabling-Security-Services`
   - `ALZ-Enforce-Region-Restriction` (Singapore `ap-southeast-1` & US East 1)
3. **Audit & Log Archive**:
   - Central S3 bucket with KMS customer-managed key encryption and automatic rotation.
   - Organizational multi-region CloudTrail with log validation.
4. **Continuous Threat Detection & Posture Management**:
   - AWS GuardDuty (with S3 and Kubernetes audit logs enabled).
   - AWS Security Hub (CIS AWS Foundations benchmark enabled).
   - AWS Config Recorder with automated rules.
5. **Central Hub Networking**:
   - Central AWS Transit Gateway (TGW).
   - AWS Resource Access Manager (RAM) for automated multi-account VPC transit.

---

## ⚡ Quick Start: Single-File Deployment

To run a fast, self-contained deployment:

```powershell
cd single-file

# 1. Initialize Terraform
terraform init

# 2. Preview Plan
terraform plan

# 3. Apply Infrastructure
terraform apply
```

---

## 📚 Documentation & Single-Account Simulation
- [ALL_PROJECT_08_SINGLE_FILE.md](ALL_PROJECT_08_SINGLE_FILE.md): **Complete Single-Account Landing Zone Simulation Reference** (all code, Phases 1–7, cost matrix, and commands in one file).
- [docs/implementation-roadmap.md](docs/implementation-roadmap.md): 7-Phase Implementation Roadmap with cost guardrails.
- [docs/phase-01-account-preparation.md](docs/phase-01-account-preparation.md): Read-only AWS CloudShell & PowerShell account audit guide.
- [ARCHITECTURE.md](ARCHITECTURE.md): Detailed multi-account design and traffic flow.
- [INTERVIEW-QUESTIONS.md](INTERVIEW-QUESTIONS.md): 5 deep-dive technical interview questions and answers.
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md): Production incident runbooks and debug steps.

### Phase 1 Read-Only Check Scripts
- CloudShell / Bash: [`scripts/phase1-account-prep.sh`](scripts/phase1-account-prep.sh)
- Windows PowerShell: [`scripts/phase1-account-prep.ps1`](scripts/phase1-account-prep.ps1)

---

## 👤 Author
- **Pavithran S** - [GitHub @Pavi786](https://github.com/Pavi786)
