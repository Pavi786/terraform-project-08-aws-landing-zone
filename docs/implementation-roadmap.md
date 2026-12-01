# Project 08 — AWS Landing Zone Implementation Roadmap (Phases 1–7)

This roadmap walks you step-by-step from a **read-only account inspection** (zero cost, zero changes) to a **fully automated, Terraform-managed AWS Landing Zone baseline**.

---

## Phase Overview & Cost Safety

| Phase | Name | What You Do | Estimated AWS Cost |
| :--- | :--- | :--- | :--- |
| **Phase 1** | **Account Preparation** | Verify account ID, IAM permissions, MFA, region, billing alerts, and existing resources (Read-Only) | **\$0.00** |
| **Phase 2** | **Centralized Logging** | Create encrypted, versioned, private S3 bucket with TLS-only bucket policy | **~\$0.02/GB/month** (pennies in lab) |
| **Phase 3** | **Audit Logging** | Enable CloudTrail for management events delivering logs to the central S3 bucket | **\$0.00** (1st copy of management events is AWS Free Tier) |
| **Phase 4** | **Configuration Compliance** | Enable AWS Config recorder + delivery channel + managed rules (`s3-bucket-public-read-prohibited`, `root-account-mfa-enabled`) | **~\$0.003 per recorded item** + **\$0.001 per rule evaluation** (~1–3 USD/month if kept running; **destroy after lab**) |
| **Phase 5** | **Threat Detection** | Check pricing & trial status, then enable GuardDuty (30-day free trial for new accounts) & Security Hub | **Check trial first!** After trial: GuardDuty & Security Hub charge by log volume / checks |
| **Phase 6** | **Monitoring & FinOps** | Configure CloudWatch alarms/SNS notifications and AWS Budgets cost alert (`$5` / `$10` threshold) | **\$0.00** (1st 2 action-enabled Budgets free; 10 CloudWatch alarms Free Tier) |
| **Phase 7** | **Terraform Automation** | Rebuild & validate the full baseline cleanly in Terraform (`single-file/` or `environments/`) and verify teardown | Controlled (`terraform apply` / `terraform destroy`) |

---

## Detailed Phase-by-Phase Execution

### Phase 1 – Account Preparation (Start Here)
- **Guide:** [`docs/phase-01-account-preparation.md`](./phase-01-account-preparation.md)
- **CloudShell Script:** [`scripts/phase1-account-prep.sh`](../scripts/phase1-account-prep.sh)
- **PowerShell Script:** [`scripts/phase1-account-prep.ps1`](../scripts/phase1-account-prep.ps1)
- **Goal:** Confirm who you are (`aws sts get-caller-identity`), verify Root MFA, confirm your target region (`ap-southeast-1`), check existing AWS Budgets, and inventory any running resources so nothing surprises your bill.

### Phase 2 – Centralized Logging
- Create a dedicated S3 bucket (unique name: `alz-logs-<account-id>-<region>`).
- Enable **Versioning** (`Enabled`), **Server-Side Encryption** (SSE-S3 or KMS CMK), and **Block Public Access** (all 4 flags `true`).
- Apply a bucket policy denying non-HTTPS (`aws:SecureTransport = false`) requests.

### Phase 3 – Audit Logging
- Create a Multi-Region **CloudTrail** trail (`include_global_service_events = true`, `enable_log_file_validation = true`).
- Deliver management event logs into the Phase 2 S3 bucket.
- **Note:** Your first trail recording management events in AWS is free of CloudTrail recording charges (you only pay standard S3 storage).

### Phase 4 – Configuration Compliance
- Create an **AWS Config** IAM role, Configuration Recorder (`all_supported = true`), and Delivery Channel pointing to the Phase 2 S3 bucket.
- Add baseline AWS Managed Rules:
  - `ROOT_ACCOUNT_MFA_ENABLED`
  - `S3_BUCKET_PUBLIC_READ_PROHIBITED`
- Change a resource tag or S3 setting to observe AWS Config recording configuration snapshots and timeline history.

### Phase 5 – Threat Detection (Check Costs Before Enabling)
- **Before enabling:** Check whether your account has already used the **Amazon GuardDuty 30-day free trial** and **AWS Security Hub 30-day free trial**.
- Enable GuardDuty detector and Security Hub (CIS AWS Foundations Benchmark / AWS Foundational Security Best Practices).
- **Important:** Disable/destroy both after your lab demo so ongoing per-finding/per-GB charges do not accrue.

### Phase 6 – Monitoring & FinOps
- Create an **AWS Budgets** monthly cost budget (e.g., `$5 USD`) with SNS/email notifications at 80% and 100% forecasted spend.
- Configure a **CloudWatch Alarm** + **SNS Topic** for root login events or unauthorized API calls via CloudTrail metric filters.

### Phase 7 – Terraform Automation
- Tear down any manual Phase 2–6 test clicks (or import them via `import {}` blocks).
- Run the automated Terraform baseline in [`single-file/main.tf`](../single-file/main.tf):
  ```powershell
  cd single-file
  terraform init
  terraform validate
  terraform plan
  terraform apply
  ```
- When finished demonstrating or testing, cleanly destroy all lab resources:
  ```powershell
  terraform destroy
  ```
