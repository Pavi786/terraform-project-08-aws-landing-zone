# 🏗️ Project 08 — AWS Landing Zone (Single-Account Simulation)

### 📋 Complete Master Guide, Visual Architecture & Single-File Terraform Blueprint

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5.0-623CE4?logo=terraform&logoColor=white)](https://www.terraform.io)
[![AWS Provider](https://img.shields.io/badge/AWS-Provider%205.x-FF9900?logo=amazon-aws&logoColor=white)](https://registry.terraform.io/providers/hashicorp/aws/latest)
[![Mode](https://img.shields.io/badge/Mode-Single--Account%20Simulation-2EA44F)](single-file/main.tf)
[![Region](https://img.shields.io/badge/Default%20Region-ap--southeast--1%20(Singapore)-0078D4)](single-file/terraform.tfvars.example)

> **🎯 Goal:** Simulate a production **AWS Landing Zone (Phases 1–7)** safely inside a **single AWS account** without triggering multi-account AWS Organizations errors or unexpected hourly network charges.

---

## 🗂️ Table of Contents

| # | Phase / Section | What It Does (Plain English) | Est. Cost |
|---|---|---|---|
| 🧠 **Overview** | [1. Single-Account Simulation & Visual Architecture](#-1-single-account-simulation--visual-architecture) | Visual architecture diagram and how 1-account simulation works | `Free` |
| 🔍 **Phase 1** | [2. Account Preparation (Read-Only)](#-2-phase-1--account-preparation-read-only) | Inspect your AWS account safely & harden password policy | **USD 0.00** |
| 🗄️ **Phase 2** | [3. Centralized Logging (S3 + KMS)](#-3-phase-2--centralized-logging-s3--kms) | Build a locked, encrypted vault for all audit logs | ~USD 0.03/day |
| 📜 **Phase 3** | [4. Audit Logging (CloudTrail)](#-4-phase-3--audit-logging-cloudtrail) | Record every API click & CLI call across all AWS regions | Free Trail |
| 🛡️ **Phase 4** | [5. Configuration Compliance (AWS Config)](#-5-phase-4--configuration-compliance-aws-config) | Continuously check if buckets are private & Root MFA is ON | ~USD 0.003/item |
| 🚨 **Phase 5** | [6. Threat Detection (Cost-Guarded)](#-6-phase-5--threat-detection-cost-guarded) | Cost-guarded toggles (`false` by default until trial checked) | Guarded |
| 💰 **Phase 6** | [7. Monitoring & FinOps (Alarms + Budgets)](#-7-phase-6--monitoring--finops-alarms--budgets) | Instant email alert if Root is used or monthly spend hits USD 5 | **USD 0.00** |
| 🧩 **Full Code** | [8. Complete Single-File Terraform Code (`single-file/main.tf`)](#-8-complete-single-file-terraform-code-single-filemaintf) | Every single line of Terraform (`Phase 1–7 + Outputs`) in one block | — |
| 🚀 **Commands** | [9. Deployment, Verification, Troubleshooting & Cleanup](#-9-deployment-verification-troubleshooting--cleanup) | Exact commands to apply, test live in AWS, and cleanly destroy | — |

---

## 🏛️ 1. Single-Account Simulation & Visual Architecture

> **🧑‍🍳 Layman Explanation:**
> Normally, a real enterprise AWS Landing Zone uses **5 to 10 separate AWS accounts** (one for Billing, one for Security, one for Logs, one for Production apps).
> When practicing on your **personal/demo single AWS account**, trying to create multi-account Organizations SCPs fails (`AWSOrganizationsNotInUseException`), and leaving a multi-account Transit Gateway running costs ~USD 0.05/hour even when idle.
>
> So in this **Single-Account Landing Zone Simulation**, we deploy the **exact same 7-Phase security, audit, compliance, monitoring, and FinOps guardrails** safely inside **one account**, with multi-account resources cleanly placed behind `false` opt-in switches!

```mermaid
flowchart TB
    subgraph AWS["☁️ Single AWS Account (ap-southeast-1 Simulation)"]
        direction TB

        subgraph P1["🔍 Phase 1: Account Prep & Baseline"]
            CS["AWS CloudShell / CLI Read-Only Audit"]
            IAM["Strict IAM Password Policy (14+ chars)"]
        end

        subgraph P2["🗄️ Phase 2: Centralized Log Archive"]
            KMS["Customer-Managed KMS Key (Auto-Rotate)"]
            S3["Private Versioned S3 Bucket (TLS-Only + Lifecycle)"]
            KMS -->|Encrypts| S3
        end

        subgraph P3["📜 Phase 3: Audit Logging"]
            CT["Multi-Region CloudTrail (All Management Events)"]
            CW["CloudWatch Log Group (/aws/cloudtrail/p08-lz-sim)"]
            CT -->|Delivers Logs| S3
            CT -->|Streams Real-Time| CW
        end

        subgraph P4["🛡️ Phase 4: Configuration Compliance"]
            CFG["AWS Config Recorder & Delivery Channel"]
            R1["Rule: s3-bucket-public-read-prohibited"]
            R2["Rule: root-account-mfa-enabled"]
            CFG -->|Snapshots| S3
            CFG --> R1
            CFG --> R2
        end

        subgraph P5["🚨 Phase 5: Threat Detection (Cost-Guarded)"]
            GD["Amazon GuardDuty (Default: OFF)"]
            SH["AWS Security Hub (Default: OFF)"]
        end

        subgraph P6["💰 Phase 6: Monitoring & FinOps"]
            MF["Metric Filter: Root Account Usage >= 1"]
            ALM["CloudWatch Alarm"]
            SNS["SNS Topic -> Email Alert"]
            BDG["AWS Budgets (USD 5/mo Guardrail -> Email)"]
            CW --> MF --> ALM --> SNS
        end
    end
```

---

## 🔍 2. Phase 1 — Account Preparation (Read-Only)

> [!NOTE]
> Phase 1 makes **zero changes** and costs **USD 0.00**. Run these read-only checks in **AWS CloudShell** (bottom-left `>_` icon in the AWS Console) before provisioning anything.

### Option A: AWS CloudShell / Bash (`scripts/phase1-account-prep.sh`)

```bash
#!/usr/bin/env bash
# ==============================================================================
# Project 08 - Phase 1: AWS Account Preparation & Read-Only Inventory
# Usage (in AWS CloudShell or local Bash):
#   chmod +x phase1-account-prep.sh
#   ./phase1-account-prep.sh ap-southeast-1
#
# Safety: 100% READ-ONLY. Makes ZERO changes and enables ZERO paid services.
# ==============================================================================

set -u

TARGET_REGION="${1:-${AWS_REGION:-ap-southeast-1}}"

echo "=================================================================="
echo " PROJECT 08 - PHASE 1: AWS ACCOUNT PREPARATION (READ-ONLY CHECK)"
echo " Target Region: $TARGET_REGION"
echo "=================================================================="

echo ""
echo "[1/7] Checking Caller Identity & Account ID..."
aws sts get-caller-identity --output table
ACCOUNT_ID=$(aws sts get-caller-identity --query "Account" --output text 2>/dev/null || echo "UNKNOWN")
CALLER_ARN=$(aws sts get-caller-identity --query "Arn" --output text 2>/dev/null || echo "UNKNOWN")
if [[ "$CALLER_ARN" == *":root" ]]; then
  echo "  [!] WARNING: Running as ROOT user. Create/use an IAM Admin user with MFA for daily work."
fi

echo ""
echo "[2/7] Checking IAM Account Summary (Root MFA & Users)..."
aws iam get-account-summary --query "SummaryMap.{RootMFAEnabled:AccountMFAEnabled,IAMUsers:Users,IAMRoles:Roles,Policies:Policies}" --output table || true
aws iam list-users --query "Users[*].[UserName,CreateDate]" --output table || true

echo ""
echo "[3/7] Checking Enabled AWS Regions..."
aws ec2 describe-regions --region "$TARGET_REGION" --query "Regions[*].[RegionName,OptInStatus]" --output table || true

echo ""
echo "[4/7] Checking AWS Budgets (FinOps Pre-Check)..."
if [[ "$ACCOUNT_ID" != "UNKNOWN" ]]; then
  aws budgets describe-budgets --account-id "$ACCOUNT_ID" --query "Budgets[*].[BudgetName,BudgetLimit.Amount,BudgetLimit.Unit,TimeUnit]" --output table 2>/dev/null || echo "  No budgets configured yet (or budgets permission missing)."
fi

echo ""
echo "[5/7] Inventorying Existing Global S3 Buckets..."
aws s3api list-buckets --query "Buckets[*].[Name,CreationDate]" --output table || true

echo ""
echo "[6/7] Inventorying Existing Compute, Network & Database Resources in $TARGET_REGION..."
echo "--- VPCs ---"
aws ec2 describe-vpcs --region "$TARGET_REGION" --query "Vpcs[*].[VpcId,CidrBlock,IsDefault]" --output table || true

echo "--- EC2 Instances ---"
aws ec2 describe-instances --region "$TARGET_REGION" --query "Reservations[*].Instances[*].[InstanceId,InstanceType,State.Name,Tags[?Key=='Name'].Value|[0]]" --output table || true

echo "--- NAT Gateways (Watch for hourly charges!) ---"
aws ec2 describe-nat-gateways --region "$TARGET_REGION" --query "NatGateways[*].[NatGatewayId,State,VpcId]" --output table || true

echo "--- Elastic IPs ---"
aws ec2 describe-addresses --region "$TARGET_REGION" --query "Addresses[*].[PublicIp,AllocationId,AssociationId]" --output table || true

echo "--- Application/Network Load Balancers ---"
aws elbv2 describe-load-balancers --region "$TARGET_REGION" --query "LoadBalancers[*].[LoadBalancerName,Type,State.Code]" --output table || true

echo "--- RDS Databases ---"
aws rds describe-db-instances --region "$TARGET_REGION" --query "DBInstances[*].[DBInstanceIdentifier,DBInstanceClass,DBInstanceStatus]" --output table || true

echo ""
echo "[7/7] Checking Existing Landing Zone & Security Services in $TARGET_REGION..."
echo "--- AWS Organizations ---"
aws organizations describe-organization --output table 2>/dev/null || echo "  Standalone account (not part of an AWS Organization)."

echo "--- CloudTrail Trails ---"
aws cloudtrail describe-trails --region "$TARGET_REGION" --query "trailList[*].[Name,S3BucketName,IsMultiRegionTrail]" --output table || true

echo "--- AWS Config Recorders ---"
aws configservice describe-configuration-recorders --region "$TARGET_REGION" --output table || true

echo "--- GuardDuty Detectors ---"
aws guardduty list-detectors --region "$TARGET_REGION" --output table || true

echo "--- Security Hub ---"
aws securityhub describe-hub --region "$TARGET_REGION" --output table 2>/dev/null || echo "  Security Hub is NOT enabled."

echo ""
echo "=================================================================="
echo " PHASE 1 CHECK COMPLETE - Zero changes made, USD 0.00 spent."
echo "=================================================================="
```

### Option B: Local Windows PowerShell (`scripts/phase1-account-prep.ps1`)

```powershell
<#
.SYNOPSIS
  Project 08 - Phase 1: AWS Account Preparation & Read-Only Inventory (PowerShell)
.DESCRIPTION
  100% read-only inspection of AWS account identity, IAM MFA posture, budgets,
  existing resources, and security baseline status before deploying Landing Zone.
.EXAMPLE
  .\phase1-account-prep.ps1 -Region ap-southeast-1
#>

param (
    [string]$Region = "ap-southeast-1"
)

if (-not (Get-Command aws -ErrorAction SilentlyContinue)) {
    Write-Host "[!] AWS CLI ('aws') is not installed in this local PowerShell terminal." -ForegroundColor Yellow
    Write-Host "    Tip: Run 'scripts/phase1-account-prep.sh' directly in AWS CloudShell instead!" -ForegroundColor Cyan
    exit 1
}

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host " PROJECT 08 - PHASE 1: AWS ACCOUNT PREPARATION (READ-ONLY CHECK)" -ForegroundColor Cyan
Write-Host " Target Region: $Region" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

Write-Host "`n[1/7] Checking Caller Identity & Account ID..." -ForegroundColor Green
aws sts get-caller-identity --output table
$accountId = aws sts get-caller-identity --query "Account" --output text 2>$null
$callerArn = aws sts get-caller-identity --query "Arn" --output text 2>$null
if ($callerArn -like "*:root") {
    Write-Host "  [!] WARNING: Running as ROOT user. Prefer an IAM Admin user with MFA." -ForegroundColor Yellow
}

Write-Host "`n[2/7] Checking IAM Account Summary (Root MFA & Users)..." -ForegroundColor Green
aws iam get-account-summary --query "SummaryMap.{RootMFAEnabled:AccountMFAEnabled,IAMUsers:Users,IAMRoles:Roles,Policies:Policies}" --output table
aws iam list-users --query "Users[*].[UserName,CreateDate]" --output table

Write-Host "`n[3/7] Checking Enabled AWS Regions..." -ForegroundColor Green
aws ec2 describe-regions --region $Region --query "Regions[*].[RegionName,OptInStatus]" --output table

Write-Host "`n[4/7] Checking AWS Budgets (FinOps Pre-Check)..." -ForegroundColor Green
if ($accountId) {
    aws budgets describe-budgets --account-id $accountId --query "Budgets[*].[BudgetName,BudgetLimit.Amount,BudgetLimit.Unit,TimeUnit]" --output table 2>$null
}

Write-Host "`n[5/7] Inventorying Existing Global S3 Buckets..." -ForegroundColor Green
aws s3api list-buckets --query "Buckets[*].[Name,CreationDate]" --output table

Write-Host "`n[6/7] Inventorying Compute, Network & DB Resources in $Region..." -ForegroundColor Green
aws ec2 describe-vpcs --region $Region --query "Vpcs[*].[VpcId,CidrBlock,IsDefault]" --output table
aws ec2 describe-instances --region $Region --query "Reservations[*].Instances[*].[InstanceId,InstanceType,State.Name,Tags[?Key=='Name'].Value|[0]]" --output table
aws ec2 describe-nat-gateways --region $Region --query "NatGateways[*].[NatGatewayId,State,VpcId]" --output table
aws ec2 describe-addresses --region $Region --query "Addresses[*].[PublicIp,AllocationId,AssociationId]" --output table
aws elbv2 describe-load-balancers --region $Region --query "LoadBalancers[*].[LoadBalancerName,Type,State.Code]" --output table
aws rds describe-db-instances --region $Region --query "DBInstances[*].[DBInstanceIdentifier,DBInstanceClass,DBInstanceStatus]" --output table

Write-Host "`n[7/7] Checking Existing Security & Governance Services in $Region..." -ForegroundColor Green
aws organizations describe-organization --output table 2>$null
aws cloudtrail describe-trails --region $Region --query "trailList[*].[Name,S3BucketName,IsMultiRegionTrail]" --output table
aws configservice describe-configuration-recorders --region $Region --output table
aws guardduty list-detectors --region $Region --output table
aws securityhub describe-hub --region $Region --output table 2>$null

Write-Host "`n==================================================================" -ForegroundColor Cyan
Write-Host " PHASE 1 CHECK COMPLETE - Zero changes made, `$0.00 spent." -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan
```

### Phase 1 Terraform Code (Account Context & IAM Password Policy)

```hcl
# PHASE 1: ACCOUNT PREPARATION & CONTEXT
# ------------------------------------------------------------------------------
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
  prefix     = "p08-${var.environment}"
}

# Harden IAM Account Password Policy (Zero cost)
resource "aws_iam_account_password_policy" "strict" {
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_uppercase_characters   = true
  require_numbers                = true
  require_symbols                = true
  allow_users_to_change_password = true
  max_password_age               = 90
  password_reuse_prevention      = 5
}
```

---

## 🗄️ 3. Phase 2 — Centralized Logging (S3 + KMS)

> **🧑‍🍳 Layman Explanation:**
> Before turning on security cameras (CloudTrail & Config), you build a **fireproof vault** to store the footage.
> - **KMS Key:** Locks the logs with your own encryption key (rotates automatically).
> - **S3 Bucket:** Versioning ON, all 4 Public Access Block flags ON, HTTP (non-SSL) explicitly **Denied**, and lifecycle moves old logs to cheaper storage after 30 days.
> - **Lab Safety:** `force_destroy = true` ensures `terraform destroy` cleans up cleanly when your demo ends.

```hcl
# PHASE 2: CENTRALIZED LOGGING (KMS + ENCRYPTED, VERSIONED, PRIVATE S3 BUCKET)
# ------------------------------------------------------------------------------
resource "aws_kms_key" "log_archive_key" {
  description             = "KMS key for Single-Account Landing Zone Audit & Log Archive"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccountPermissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudTrailAndConfigUseOfKey"
        Effect = "Allow"
        Principal = {
          Service = [
            "cloudtrail.amazonaws.com",
            "config.amazonaws.com",
            "logs.${local.region}.amazonaws.com"
          ]
        }
        Action = [
          "kms:GenerateDataKey*",
          "kms:DescribeKey",
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_kms_alias" "log_archive_key_alias" {
  name          = "alias/${local.prefix}-log-archive-${random_string.suffix.result}"
  target_key_id = aws_kms_key.log_archive_key.key_id
}

resource "aws_s3_bucket" "central_log_bucket" {
  bucket        = "${local.prefix}-logs-${local.account_id}-${random_string.suffix.result}"
  force_destroy = var.force_destroy_log_bucket
}

resource "aws_s3_bucket_versioning" "central_log_versioning" {
  bucket = aws_s3_bucket.central_log_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "central_log_encryption" {
  bucket = aws_s3_bucket.central_log_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.log_archive_key.arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "central_log_public_block" {
  bucket                  = aws_s3_bucket.central_log_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "central_log_lifecycle" {
  bucket = aws_s3_bucket.central_log_bucket.id

  rule {
    id     = "archive-and-expire-old-logs"
    status = "Enabled"

    filter {}

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    expiration {
      days = 365
    }
  }
}

resource "aws_s3_bucket_policy" "central_log_policy" {
  bucket = aws_s3_bucket.central_log_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureHTTPTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.central_log_bucket.arn,
          "${aws_s3_bucket.central_log_bucket.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.central_log_bucket.arn}/AWSLogs/${local.account_id}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      },
      {
        Sid    = "AWSConfigBucketPermissionsCheck"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid    = "AWSConfigBucketExistenceCheck"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid    = "AWSConfigBucketDelivery"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.central_log_bucket.arn}/AWSLogs/${local.account_id}/Config/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}
```

---

## 📜 4. Phase 3 — Audit Logging (CloudTrail)

> **🧑‍🍳 Layman Explanation:**
> CloudTrail is the **CCTV camera** of your AWS account. Every time anyone logs in, creates a bucket, or changes a security group, CloudTrail writes a signed receipt to your **S3 vault** (Phase 2) and streams live events to **CloudWatch Logs** (for real-time alarms in Phase 6).

```hcl
# PHASE 3: AUDIT LOGGING (CLOUDTRAIL -> S3 + CLOUDWATCH LOGS)
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "cloudtrail_logs" {
  name              = "/aws/cloudtrail/${local.prefix}"
  retention_in_days = 14
}

resource "aws_iam_role" "cloudtrail_cw_role" {
  name = "${local.prefix}-cloudtrail-cw-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy" "cloudtrail_cw_policy" {
  name = "${local.prefix}-cloudtrail-cw-policy"
  role = aws_iam_role.cloudtrail_cw_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.cloudtrail_logs.arn}:*"
      }
    ]
  })
}

resource "aws_cloudtrail" "baseline_trail" {
  name                          = "${local.prefix}-audit-trail"
  s3_bucket_name                = aws_s3_bucket.central_log_bucket.id
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  kms_key_id                    = aws_kms_key.log_archive_key.arn
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.cloudtrail_logs.arn}:*"
  cloud_watch_logs_role_arn     = aws_iam_role.cloudtrail_cw_role.arn

  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  depends_on = [
    aws_s3_bucket_policy.central_log_policy,
    aws_iam_role_policy.cloudtrail_cw_policy
  ]
}
```

---

## 🛡️ 5. Phase 4 — Configuration Compliance (AWS Config)

> **🧑‍🍳 Layman Explanation:**
> CloudTrail tells you *who clicked what*; **AWS Config** takes a continuous **snapshot of how resources are configured** and flags rules like:
> - *"Did anyone make an S3 bucket public?"* (`S3_BUCKET_PUBLIC_READ_PROHIBITED`)
> - *"Is Root MFA still turned on?"* (`ROOT_ACCOUNT_MFA_ENABLED`)

> [!IMPORTANT]
> AWS allows only **one** AWS Config Recorder per region per account. If you already enabled AWS Config manually in `ap-southeast-1`, set `enable_aws_config = false` (or import the existing recorder).

```hcl
# PHASE 4: CONFIGURATION COMPLIANCE (AWS CONFIG & MANAGED RULES)
# ------------------------------------------------------------------------------
resource "aws_iam_role" "config_role" {
  count = var.enable_aws_config ? 1 : 0
  name  = "${local.prefix}-aws-config-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "config_policy" {
  count      = var.enable_aws_config ? 1 : 0
  role       = aws_iam_role.config_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

resource "aws_config_configuration_recorder" "recorder" {
  count    = var.enable_aws_config ? 1 : 0
  name     = "${local.prefix}-config-recorder"
  role_arn = aws_iam_role.config_role[0].arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

resource "aws_config_delivery_channel" "channel" {
  count          = var.enable_aws_config ? 1 : 0
  name           = "${local.prefix}-config-delivery"
  s3_bucket_name = aws_s3_bucket.central_log_bucket.id

  snapshot_delivery_properties {
    delivery_frequency = "TwentyFour_Hours"
  }

  depends_on = [
    aws_config_configuration_recorder.recorder,
    aws_s3_bucket_policy.central_log_policy
  ]
}

resource "aws_config_configuration_recorder_status" "status" {
  count      = var.enable_aws_config ? 1 : 0
  name       = aws_config_configuration_recorder.recorder[0].name
  is_enabled = true
  depends_on = [aws_config_delivery_channel.channel]
}

resource "aws_config_config_rule" "s3_public_read_prohibited" {
  count       = var.enable_aws_config ? 1 : 0
  name        = "${local.prefix}-s3-public-read-prohibited"
  description = "Checks that Amazon S3 buckets do not allow public read access"

  source {
    owner             = "AWS"
    source_identifier = "S3_BUCKET_PUBLIC_READ_PROHIBITED"
  }

  depends_on = [aws_config_configuration_recorder_status.status]
}

resource "aws_config_config_rule" "root_mfa_enabled" {
  count       = var.enable_aws_config ? 1 : 0
  name        = "${local.prefix}-root-account-mfa-enabled"
  description = "Checks whether the root user of the AWS account has MFA enabled"

  source {
    owner             = "AWS"
    source_identifier = "ROOT_ACCOUNT_MFA_ENABLED"
  }

  depends_on = [aws_config_configuration_recorder_status.status]
}
```

---

## 🚨 6. Phase 5 — Threat Detection (Cost-Guarded)

> [!WARNING]
> **Cost Guardrail:** GuardDuty and Security Hub offer a 30-day free trial only on accounts that have **never enabled them before**. Once the trial ends, they bill based on CloudTrail/VPC Flow Log volume and security checks.
> Therefore, `enable_guardduty` and `enable_securityhub` default to **`false`** in `single-file/main.tf`. Check AWS Billing / Free Trial status in the console before setting them to `true`.

```hcl
# PHASE 5: THREAT DETECTION (GUARDDUTY & SECURITY HUB — COST-CONTROLLED)
# ------------------------------------------------------------------------------
resource "aws_guardduty_detector" "primary" {
  count  = var.enable_guardduty ? 1 : 0
  enable = true

  datasources {
    s3_logs {
      enable = true
    }
  }
}

resource "aws_securityhub_account" "primary" {
  count                     = var.enable_securityhub ? 1 : 0
  enable_default_standards  = true
  control_finding_generator = "SECURITY_CONTROL"
}
```

---

## 💰 7. Phase 6 — Monitoring & FinOps (Alarms + Budgets)

> **🧑‍🍳 Layman Explanation:**
> 1. **Security Alarm:** If anyone logs in or runs an action using the **AWS Root User**, CloudWatch spots it inside the CloudTrail log stream and immediately emails you via **SNS**.
> 2. **FinOps Budget:** Watches your AWS bill every day and emails you if actual spend crosses **80%** or forecasted spend crosses **100%** of your **USD 5/month** limit.

```hcl
# PHASE 6: MONITORING & FINOPS (CLOUDWATCH SECURITY ALERTS & AWS BUDGETS)
# ------------------------------------------------------------------------------
resource "aws_sns_topic" "security_alerts" {
  name = "${local.prefix}-security-alerts"
}

resource "aws_sns_topic_subscription" "security_email" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Detect Root Account Usage in CloudTrail Logs
resource "aws_cloudwatch_log_metric_filter" "root_account_usage" {
  name           = "${local.prefix}-root-usage-filter"
  pattern        = "{ $.userIdentity.type = \"Root\" && $.userIdentity.invokedBy NOT EXISTS && $.eventType != \"AwsServiceEvent\" }"
  log_group_name = aws_cloudwatch_log_group.cloudtrail_logs.name

  metric_transformation {
    name      = "RootAccountUsageCount"
    namespace = "LandingZone/SecurityMetrics"
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "root_account_usage_alarm" {
  alarm_name          = "${local.prefix}-root-account-usage-alarm"
  alarm_description   = "Triggers whenever AWS Root account performs API/Console actions"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "RootAccountUsageCount"
  namespace           = "LandingZone/SecurityMetrics"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]
}

# FinOps: Monthly Cost Alert Budget
resource "aws_budgets_budget" "monthly_cost_guardrail" {
  count        = var.enable_budgets ? 1 : 0
  name         = "${local.prefix}-monthly-finops-budget"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_limit_usd
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}
```

### Phase 7 Optional Multi-Account Extensions (Disabled in Single-Account Simulation)

```hcl
# PHASE 7 OPTIONAL: MULTI-ACCOUNT ORGANIZATIONS, SCPs & TRANSIT GATEWAY
# (Disabled by default for Single-Account Landing Zone Simulation)
# ------------------------------------------------------------------------------
resource "aws_organizations_organization" "org" {
  count = var.enable_organizations ? 1 : 0
  aws_service_access_principals = [
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "securityhub.amazonaws.com"
  ]
  feature_set          = "ALL"
  enabled_policy_types = ["SERVICE_CONTROL_POLICY"]
}

resource "aws_organizations_organizational_unit" "security_ou" {
  count     = var.enable_organizations ? 1 : 0
  name      = "Security"
  parent_id = aws_organizations_organization.org[0].roots[0].id
}

resource "aws_organizations_organizational_unit" "workloads_ou" {
  count     = var.enable_organizations ? 1 : 0
  name      = "Workloads"
  parent_id = aws_organizations_organization.org[0].roots[0].id
}

resource "aws_organizations_policy" "deny_disabling_security" {
  count       = var.enable_organizations ? 1 : 0
  name        = "ALZ-Deny-Disabling-Security-Services"
  description = "Prevents disabling CloudTrail, Config, or GuardDuty"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenySecurityModifications"
        Effect = "Deny"
        Action = [
          "cloudtrail:DeleteTrail",
          "cloudtrail:StopLogging",
          "config:DeleteConfigurationRecorder",
          "config:StopConfigurationRecorder",
          "guardduty:DeleteDetector"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_ec2_transit_gateway" "central_tgw" {
  count                           = var.enable_transit_gateway ? 1 : 0
  description                     = "Central Hub Transit Gateway for Multi-Account Landing Zone"
  amazon_side_asn                 = 64512
  auto_accept_shared_attachments  = "enable"
  default_route_table_association = "enable"
  default_route_table_propagation = "enable"
  dns_support                     = "enable"

  tags = {
    Name = "${local.prefix}-central-tgw"
  }
}
```

---

## 🧩 8. Complete Single-File Terraform Code (`single-file/main.tf`)

> [!TIP]
> You can deploy the **entire 7-Phase Single-Account Landing Zone Simulation** using **only this single file**: [`single-file/main.tf`](single-file/main.tf).
> Validated cleanly with `terraform fmt` and `terraform validate` (**0 errors, 0 warnings**).

```hcl
# ==============================================================================
# PROJECT 08: AWS LANDING ZONE — SINGLE-ACCOUNT SIMULATION (PHASES 1–7)
# Region: Configurable (Default: ap-southeast-1 Singapore)
#
# Maps 1-to-1 to the 7-Phase Implementation Roadmap:
#   Phase 1: Account Context & IAM Baseline
#   Phase 2: Centralized Logging (Encrypted, Versioned, Private S3 Bucket)
#   Phase 3: Audit Logging (CloudTrail Management Events -> S3 & CloudWatch)
#   Phase 4: Configuration Compliance (AWS Config Recorder & Managed Rules)
#   Phase 5: Threat Detection (GuardDuty & Security Hub - Cost-Guarded Toggles)
#   Phase 6: Monitoring & FinOps (CloudWatch Alarms, SNS Alerts, AWS Budgets)
#   Phase 7: Optional Multi-Account / Hub Extensions (Orgs, SCPs, Transit Gateway)
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "terraform-project-08-aws-landing-zone"
      Mode        = "Single-Account-Simulation"
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}

# ------------------------------------------------------------------------------
# VARIABLES
# ------------------------------------------------------------------------------
variable "aws_region" {
  type        = string
  description = "Target AWS region for the Single-Account Landing Zone simulation"
  default     = "ap-southeast-1"
}

variable "environment" {
  type        = string
  description = "Environment label for resource naming and tags"
  default     = "lz-sim"
}

variable "alert_email" {
  type        = string
  description = "Email address for CloudWatch Security Alerts and AWS Budgets notifications"
  default     = "alerts@example.com"
}

variable "monthly_budget_limit_usd" {
  type        = string
  description = "Monthly AWS FinOps budget limit in USD"
  default     = "5"
}

variable "force_destroy_log_bucket" {
  type        = bool
  description = "Set true for lab/demo so terraform destroy can clean up the S3 log bucket"
  default     = true
}

# Cost-Controlled Feature Toggles
variable "enable_aws_config" {
  type        = bool
  description = "Phase 4: Enable AWS Config recorder and compliance rules (~$0.003/item recorded)"
  default     = true
}

variable "enable_guardduty" {
  type        = bool
  description = "Phase 5: Enable Amazon GuardDuty (Check 30-day free trial / regional pricing first)"
  default     = false
}

variable "enable_securityhub" {
  type        = bool
  description = "Phase 5: Enable AWS Security Hub (Check 30-day free trial / regional pricing first)"
  default     = false
}

variable "enable_budgets" {
  type        = bool
  description = "Phase 6: Enable AWS Budgets monthly FinOps cost alert"
  default     = true
}

# Optional Multi-Account Extensions (Keep false for Single-Account Simulation)
variable "enable_organizations" {
  type        = bool
  description = "Phase 7 Optional: Create AWS Organization, OUs, and SCP guardrails (Standalone root only)"
  default     = false
}

variable "enable_transit_gateway" {
  type        = bool
  description = "Phase 7 Optional: Provision Central Transit Gateway (~$0.05/hr - off by default for simulation)"
  default     = false
}

# ------------------------------------------------------------------------------
# PHASE 1: ACCOUNT PREPARATION & CONTEXT
# ------------------------------------------------------------------------------
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
  prefix     = "p08-${var.environment}"
}

# Harden IAM Account Password Policy (Zero cost)
resource "aws_iam_account_password_policy" "strict" {
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_uppercase_characters   = true
  require_numbers                = true
  require_symbols                = true
  allow_users_to_change_password = true
  max_password_age               = 90
  password_reuse_prevention      = 5
}

# ------------------------------------------------------------------------------
# PHASE 2: CENTRALIZED LOGGING (KMS + ENCRYPTED, VERSIONED, PRIVATE S3 BUCKET)
# ------------------------------------------------------------------------------
resource "aws_kms_key" "log_archive_key" {
  description             = "KMS key for Single-Account Landing Zone Audit & Log Archive"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootAccountPermissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudTrailAndConfigUseOfKey"
        Effect = "Allow"
        Principal = {
          Service = [
            "cloudtrail.amazonaws.com",
            "config.amazonaws.com",
            "logs.${local.region}.amazonaws.com"
          ]
        }
        Action = [
          "kms:GenerateDataKey*",
          "kms:DescribeKey",
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_kms_alias" "log_archive_key_alias" {
  name          = "alias/${local.prefix}-log-archive-${random_string.suffix.result}"
  target_key_id = aws_kms_key.log_archive_key.key_id
}

resource "aws_s3_bucket" "central_log_bucket" {
  bucket        = "${local.prefix}-logs-${local.account_id}-${random_string.suffix.result}"
  force_destroy = var.force_destroy_log_bucket
}

resource "aws_s3_bucket_versioning" "central_log_versioning" {
  bucket = aws_s3_bucket.central_log_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "central_log_encryption" {
  bucket = aws_s3_bucket.central_log_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.log_archive_key.arn
      sse_algorithm     = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "central_log_public_block" {
  bucket                  = aws_s3_bucket.central_log_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "central_log_lifecycle" {
  bucket = aws_s3_bucket.central_log_bucket.id

  rule {
    id     = "archive-and-expire-old-logs"
    status = "Enabled"

    filter {}

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    expiration {
      days = 365
    }
  }
}

resource "aws_s3_bucket_policy" "central_log_policy" {
  bucket = aws_s3_bucket.central_log_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureHTTPTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.central_log_bucket.arn,
          "${aws_s3_bucket.central_log_bucket.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.central_log_bucket.arn}/AWSLogs/${local.account_id}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      },
      {
        Sid    = "AWSConfigBucketPermissionsCheck"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid    = "AWSConfigBucketExistenceCheck"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid    = "AWSConfigBucketDelivery"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.central_log_bucket.arn}/AWSLogs/${local.account_id}/Config/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}

# ------------------------------------------------------------------------------
# PHASE 3: AUDIT LOGGING (CLOUDTRAIL -> S3 + CLOUDWATCH LOGS)
# ------------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "cloudtrail_logs" {
  name              = "/aws/cloudtrail/${local.prefix}"
  retention_in_days = 14
}

resource "aws_iam_role" "cloudtrail_cw_role" {
  name = "${local.prefix}-cloudtrail-cw-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy" "cloudtrail_cw_policy" {
  name = "${local.prefix}-cloudtrail-cw-policy"
  role = aws_iam_role.cloudtrail_cw_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.cloudtrail_logs.arn}:*"
      }
    ]
  })
}

resource "aws_cloudtrail" "baseline_trail" {
  name                          = "${local.prefix}-audit-trail"
  s3_bucket_name                = aws_s3_bucket.central_log_bucket.id
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  kms_key_id                    = aws_kms_key.log_archive_key.arn
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.cloudtrail_logs.arn}:*"
  cloud_watch_logs_role_arn     = aws_iam_role.cloudtrail_cw_role.arn

  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  depends_on = [
    aws_s3_bucket_policy.central_log_policy,
    aws_iam_role_policy.cloudtrail_cw_policy
  ]
}

# ------------------------------------------------------------------------------
# PHASE 4: CONFIGURATION COMPLIANCE (AWS CONFIG & MANAGED RULES)
# ------------------------------------------------------------------------------
resource "aws_iam_role" "config_role" {
  count = var.enable_aws_config ? 1 : 0
  name  = "${local.prefix}-aws-config-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "config_policy" {
  count      = var.enable_aws_config ? 1 : 0
  role       = aws_iam_role.config_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

resource "aws_config_configuration_recorder" "recorder" {
  count    = var.enable_aws_config ? 1 : 0
  name     = "${local.prefix}-config-recorder"
  role_arn = aws_iam_role.config_role[0].arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

resource "aws_config_delivery_channel" "channel" {
  count          = var.enable_aws_config ? 1 : 0
  name           = "${local.prefix}-config-delivery"
  s3_bucket_name = aws_s3_bucket.central_log_bucket.id

  snapshot_delivery_properties {
    delivery_frequency = "TwentyFour_Hours"
  }

  depends_on = [
    aws_config_configuration_recorder.recorder,
    aws_s3_bucket_policy.central_log_policy
  ]
}

resource "aws_config_configuration_recorder_status" "status" {
  count      = var.enable_aws_config ? 1 : 0
  name       = aws_config_configuration_recorder.recorder[0].name
  is_enabled = true
  depends_on = [aws_config_delivery_channel.channel]
}

resource "aws_config_config_rule" "s3_public_read_prohibited" {
  count       = var.enable_aws_config ? 1 : 0
  name        = "${local.prefix}-s3-public-read-prohibited"
  description = "Checks that Amazon S3 buckets do not allow public read access"

  source {
    owner             = "AWS"
    source_identifier = "S3_BUCKET_PUBLIC_READ_PROHIBITED"
  }

  depends_on = [aws_config_configuration_recorder_status.status]
}

resource "aws_config_config_rule" "root_mfa_enabled" {
  count       = var.enable_aws_config ? 1 : 0
  name        = "${local.prefix}-root-account-mfa-enabled"
  description = "Checks whether the root user of the AWS account has MFA enabled"

  source {
    owner             = "AWS"
    source_identifier = "ROOT_ACCOUNT_MFA_ENABLED"
  }

  depends_on = [aws_config_configuration_recorder_status.status]
}

# ------------------------------------------------------------------------------
# PHASE 5: THREAT DETECTION (GUARDDUTY & SECURITY HUB — COST-CONTROLLED)
# ------------------------------------------------------------------------------
resource "aws_guardduty_detector" "primary" {
  count  = var.enable_guardduty ? 1 : 0
  enable = true

  datasources {
    s3_logs {
      enable = true
    }
  }
}

resource "aws_securityhub_account" "primary" {
  count                     = var.enable_securityhub ? 1 : 0
  enable_default_standards  = true
  control_finding_generator = "SECURITY_CONTROL"
}

# ------------------------------------------------------------------------------
# PHASE 6: MONITORING & FINOPS (CLOUDWATCH SECURITY ALERTS & AWS BUDGETS)
# ------------------------------------------------------------------------------
resource "aws_sns_topic" "security_alerts" {
  name = "${local.prefix}-security-alerts"
}

resource "aws_sns_topic_subscription" "security_email" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# Detect Root Account Usage in CloudTrail Logs
resource "aws_cloudwatch_log_metric_filter" "root_account_usage" {
  name           = "${local.prefix}-root-usage-filter"
  pattern        = "{ $.userIdentity.type = \"Root\" && $.userIdentity.invokedBy NOT EXISTS && $.eventType != \"AwsServiceEvent\" }"
  log_group_name = aws_cloudwatch_log_group.cloudtrail_logs.name

  metric_transformation {
    name      = "RootAccountUsageCount"
    namespace = "LandingZone/SecurityMetrics"
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "root_account_usage_alarm" {
  alarm_name          = "${local.prefix}-root-account-usage-alarm"
  alarm_description   = "Triggers whenever AWS Root account performs API/Console actions"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "RootAccountUsageCount"
  namespace           = "LandingZone/SecurityMetrics"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]
}

# FinOps: Monthly Cost Alert Budget
resource "aws_budgets_budget" "monthly_cost_guardrail" {
  count        = var.enable_budgets ? 1 : 0
  name         = "${local.prefix}-monthly-finops-budget"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_limit_usd
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}

# ------------------------------------------------------------------------------
# PHASE 7 OPTIONAL: MULTI-ACCOUNT ORGANIZATIONS, SCPs & TRANSIT GATEWAY
# (Disabled by default for Single-Account Landing Zone Simulation)
# ------------------------------------------------------------------------------
resource "aws_organizations_organization" "org" {
  count = var.enable_organizations ? 1 : 0
  aws_service_access_principals = [
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "securityhub.amazonaws.com"
  ]
  feature_set          = "ALL"
  enabled_policy_types = ["SERVICE_CONTROL_POLICY"]
}

resource "aws_organizations_organizational_unit" "security_ou" {
  count     = var.enable_organizations ? 1 : 0
  name      = "Security"
  parent_id = aws_organizations_organization.org[0].roots[0].id
}

resource "aws_organizations_organizational_unit" "workloads_ou" {
  count     = var.enable_organizations ? 1 : 0
  name      = "Workloads"
  parent_id = aws_organizations_organization.org[0].roots[0].id
}

resource "aws_organizations_policy" "deny_disabling_security" {
  count       = var.enable_organizations ? 1 : 0
  name        = "ALZ-Deny-Disabling-Security-Services"
  description = "Prevents disabling CloudTrail, Config, or GuardDuty"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenySecurityModifications"
        Effect = "Deny"
        Action = [
          "cloudtrail:DeleteTrail",
          "cloudtrail:StopLogging",
          "config:DeleteConfigurationRecorder",
          "config:StopConfigurationRecorder",
          "guardduty:DeleteDetector"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_ec2_transit_gateway" "central_tgw" {
  count                           = var.enable_transit_gateway ? 1 : 0
  description                     = "Central Hub Transit Gateway for Multi-Account Landing Zone"
  amazon_side_asn                 = 64512
  auto_accept_shared_attachments  = "enable"
  default_route_table_association = "enable"
  default_route_table_propagation = "enable"
  dns_support                     = "enable"

  tags = {
    Name = "${local.prefix}-central-tgw"
  }
}

# ------------------------------------------------------------------------------
# OUTPUTS
# ------------------------------------------------------------------------------
output "aws_account_id" {
  description = "Active AWS Account ID"
  value       = local.account_id
}

output "aws_region" {
  description = "Target AWS Region"
  value       = local.region
}

output "central_log_bucket_name" {
  description = "Phase 2: Central Audit & Log Archive S3 Bucket"
  value       = aws_s3_bucket.central_log_bucket.id
}

output "kms_key_arn" {
  description = "Phase 2: KMS Key ARN encrypting logs"
  value       = aws_kms_key.log_archive_key.arn
}

output "cloudtrail_arn" {
  description = "Phase 3: Multi-Region CloudTrail ARN"
  value       = aws_cloudtrail.baseline_trail.arn
}

output "cloudtrail_log_group" {
  description = "Phase 3/6: CloudWatch Log Group receiving CloudTrail management events"
  value       = aws_cloudwatch_log_group.cloudtrail_logs.name
}

output "aws_config_enabled" {
  description = "Phase 4: Whether AWS Config Recorder is enabled"
  value       = var.enable_aws_config
}

output "guardduty_detector_id" {
  description = "Phase 5: GuardDuty Detector ID (if enabled)"
  value       = var.enable_guardduty ? aws_guardduty_detector.primary[0].id : "disabled (cost-safe default)"
}

output "securityhub_status" {
  description = "Phase 5: Security Hub status"
  value       = var.enable_securityhub ? aws_securityhub_account.primary[0].id : "disabled (cost-safe default)"
}

output "sns_security_alerts_topic" {
  description = "Phase 6: SNS Topic ARN for security & root-usage alarms"
  value       = aws_sns_topic.security_alerts.arn
}

output "finops_budget_name" {
  description = "Phase 6: AWS Budgets monthly cost alert name"
  value       = var.enable_budgets ? aws_budgets_budget.monthly_cost_guardrail[0].name : "disabled"
}
```

### Example Variables (`single-file/terraform.tfvars.example`)

```hcl
# Example variables for Single-Account Landing Zone Simulation
aws_region               = "ap-southeast-1"
environment              = "lz-sim"
alert_email              = "your-email@example.com"
monthly_budget_limit_usd = "5"
force_destroy_log_bucket = true

# Phase 4: AWS Config (~$0.003 per configuration item)
enable_aws_config = true

# Phase 5: Threat Detection (Check 30-day free trial eligibility before setting to true)
enable_guardduty   = false
enable_securityhub = false

# Phase 6: FinOps Monthly Cost Alert (Free for first 2 budgets)
enable_budgets = true

# Phase 7 Optional Multi-Account Features (Keep false for Single-Account Simulation)
enable_organizations   = false
enable_transit_gateway = false
```

---

## 🚀 9. Deployment, Verification, Troubleshooting & Cleanup

### Step 1: Prepare Variables
```powershell
cd c:\Users\pavithran.s\Documents\pipelines-java-main\terraform-project-08-aws-landing-zone\single-file
Copy-Item terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars and replace alert_email with your real email address!
```

### Step 2: Initialize, Validate & Plan
```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan
```

### Step 3: Apply & Confirm SNS Email Subscription
```powershell
terraform apply
```
> [!IMPORTANT]
> After `terraform apply` finishes, check your inbox for an **"AWS Notification - Subscription Confirmation"** email and click **Confirm subscription**. Otherwise, CloudWatch root-usage alerts will stay in `PendingConfirmation`.

### Step 4: Verify Everything Live in AWS
1. **S3 Log Vault:** Open **S3** in AWS Console → locate `p08-lz-sim-logs-...` → verify *Versioning = Enabled*, *Encryption = AWS-KMS*, *Public Access = Blocked*.
2. **CloudTrail:** Open **CloudTrail → Trails** → verify `p08-lz-sim-audit-trail` is **Logging** and pointing to your S3 bucket + CloudWatch Log Group `/aws/cloudtrail/p08-lz-sim`.
3. **AWS Config:** Open **AWS Config → Rules** → watch `p08-lz-sim-s3-public-read-prohibited` and `p08-lz-sim-root-account-mfa-enabled` report `Compliant` / `Noncompliant`.
4. **AWS Budgets:** Open **Billing and Cost Management → Budgets** → verify `p08-lz-sim-monthly-finops-budget` (USD 5 limit).

### Step 5: Troubleshooting Common Lab Errors

| Error Message | Why It Happened | Exact Fix |
|---|---|---|
| `InvalidClientTokenId: The security token included in the request is invalid` | Local AWS CLI credentials expired or aren't set | Run `aws configure` or refresh your PowerShell `$env:AWS_*` credentials |
| `AWSOrganizationsNotInUseException` | Tried enabling Organizations/SCPs on a non-org member or misconfigured account | Keep `enable_organizations = false` for Single-Account Simulation |
| `MaxNumberOfConfigurationRecordersExceededException` | AWS allows only **1 Config Recorder** per region | Delete the old recorder in AWS Config Settings, or set `enable_aws_config = false` |
| `Subscription is in PendingConfirmation` | SNS email confirmation link wasn't clicked | Check spam/inbox for AWS SNS confirmation email and click **Confirm subscription** |

### Step 6: Clean Up After Demo (Zero Ongoing Cost)
```powershell
terraform destroy -auto-approve
```
> Because `force_destroy_log_bucket = true` is set by default for this lab, Terraform empties the versioned S3 log bucket automatically and deletes all resources cleanly (KMS key enters a 7-day scheduled deletion window with zero ongoing charges).
