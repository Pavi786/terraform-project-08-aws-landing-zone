# Project 08 — AWS Landing Zone (Single-Account Simulation Complete Reference)

> **Cloud:** AWS `ap-southeast-1` (Singapore, configurable)
> **Mode:** **Single-Account Landing Zone Simulation** (Phases 1–7)
> **Terraform:** `>= 1.5.0` (AWS Provider `~> 5.0`)
> **Scope:** Account Baseline, Centralized S3 Logging (KMS + Versioning + Private), CloudTrail + CloudWatch Logs, AWS Config Compliance, Cost-Guarded Threat Detection (GuardDuty & Security Hub), CloudWatch Root-Usage Alarms, SNS Alerts, AWS Budgets FinOps, and Optional Multi-Account Extensions.

---

## Table of Contents

1. [What Is a Single-Account Landing Zone Simulation?](#1-what-is-a-single-account-landing-zone-simulation)
2. [Architecture Diagram](#2-architecture-diagram)
3. [7-Phase Implementation Roadmap & Cost Safety Matrix](#3-7-phase-implementation-roadmap--cost-safety-matrix)
4. [Phase 1 — Account Preparation Scripts (Read-Only)](#4-phase-1--account-preparation-scripts-read-only)
5. [Complete Single-File Terraform Code (`single-file/main.tf`)](#5-complete-single-file-terraform-code-single-filemain-tf)
6. [Example Variables File (`single-file/terraform.tfvars.example`)](#6-example-variables-file-single-fileterraformtfvarsexample)
7. [Step-by-Step Deployment, Verification & Cleanup Commands](#7-step-by-step-deployment-verification--cleanup-commands)
8. [Troubleshooting & Cost Guardrails](#8-troubleshooting--cost-guardrails)

---

## 1. What Is a Single-Account Landing Zone Simulation?

In large enterprises, an AWS Landing Zone spans multiple AWS accounts (Management, Log Archive, Security Tooling, Shared Services, and Workloads) governed by AWS Organizations and Service Control Policies (SCPs).

For **hands-on learning, labs, interviews, and TL demos** using a single AWS account (such as `352458843311`), creating separate Organization member accounts isn't always practical—and running `aws_organizations_policy` on a standalone non-org account throws errors, while an idle Transit Gateway costs ~USD 0.05/hour.

This **Single-Account Landing Zone Simulation** gives you the **exact same security, audit, compliance, and FinOps baseline** inside one AWS account safely:
- **Zero Organization errors:** Organizations/SCPs and Transit Gateway are cleanly guarded behind `enable_organizations = false` and `enable_transit_gateway = false` toggles.
- **Cost-safe threat detection:** GuardDuty and Security Hub default to `false` until you check 30-day free trial eligibility in your account.
- **Clean teardown:** `force_destroy_log_bucket = true` lets you run `terraform destroy` cleanly after demos without `BucketNotEmpty` errors.

---

## 2. Architecture Diagram

``text
┌────────────────────────────────────────────────────────────────────────────┐
│                   SINGLE AWS ACCOUNT (LANDING ZONE SIMULATION)             │
│                          Default Region: ap-southeast-1                    │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  [PHASE 1: ACCOUNT BASELINE]                                               │
│  ├── Read-Only Inventory (CloudShell / PowerShell)                         │
│  └── Strict IAM Account Password Policy (14+ chars, rotation, reuse limit) │
│                                                                            │
│  [PHASE 2: CENTRALIZED LOG ARCHIVE]                                        │
│  ├── Customer-Managed KMS Key (Auto-rotation enabled)                      │
│  └── Private Versioned S3 Bucket (TLS-only policy + Lifecycle to IA/365d)  │
│                                                                            │
│  [PHASE 3: AUDIT LOGGING]                                                  │
│  └── Multi-Region CloudTrail ──┬──► S3 Log Bucket (Log Validation ON)      │
│                                └──► CloudWatch Log Group (14-day retain)   │
│                                                                            │
│  [PHASE 4: CONFIGURATION COMPLIANCE]                                       │
│  └── AWS Config Recorder ──► Delivery Channel (S3)                         │
│      ├── Rule: s3-bucket-public-read-prohibited                            │
│      └── Rule: root-account-mfa-enabled                                    │
│                                                                            │
│  [PHASE 5: THREAT DETECTION (Cost-Controlled Toggles)]                     │
│  ├── Amazon GuardDuty (enable_guardduty = false by default)                │
│  └── AWS Security Hub (enable_securityhub = false by default)              │
│                                                                            │
│  [PHASE 6: MONITORING & FINOPS]                                            │
│  ├── CloudWatch Metric Filter + Alarm (Root Account Usage >= 1) ──► SNS    │
│  └── AWS Budgets Monthly Cost Guardrail (USD 5 limit, 80% / 100% alerts)   │
│                                                                            │
│  [PHASE 7: OPTIONAL MULTI-ACCOUNT EXTENSIONS]                              │
│  └── AWS Organizations + OUs + SCPs + Transit Gateway (opt-in toggles)     │
└────────────────────────────────────────────────────────────────────────────┘
``

---

## 3. 7-Phase Implementation Roadmap & Cost Safety Matrix

| Phase | Pillar | Resources Created | Cost Expectation |
| :--- | :--- | :--- | :--- |
| **Phase 1** | Account Preparation | Read-only checks + IAM password policy | **USD 0.00** |
| **Phase 2** | Centralized Logging | KMS key (USD 1/mo prorated hourly when active) + S3 bucket + lifecycle | **~USD 0.03/day** (KMS key prorated) |
| **Phase 3** | Audit Logging | Multi-Region CloudTrail + IAM role + CloudWatch Log Group | **Free** (1st management trail free; minimal CW ingestion) |
| **Phase 4** | Configuration Compliance | AWS Config recorder + delivery channel + 2 managed rules | **~USD 0.003 per CI** (toggleable via `enable_aws_config`) |
| **Phase 5** | Threat Detection | GuardDuty + Security Hub | **Disabled by default** (alse) until trial verified |
| **Phase 6** | Monitoring & FinOps | SNS topic + Root-usage CloudWatch alarm + AWS Budgets | **USD 0.00** (Free Tier) |
| **Phase 7** | Terraform Automation | Full `terraform validate / plan / apply / destroy` lifecycle | Cleanly destroyed after demo |

---

## 4. Phase 1 — Account Preparation Scripts (Read-Only)

### Option A: AWS CloudShell / Bash (`scripts/phase1-account-prep.sh`)

``bash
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

``

### Option B: Windows PowerShell (`scripts/phase1-account-prep.ps1`)

``powershell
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

``

---

## 5. Complete Single-File Terraform Code (`single-file/main.tf`)

> Validated cleanly with `terraform fmt` and `terraform validate` (**0 errors, 0 warnings**).

``hcl
# ==============================================================================
# PROJECT 08: AWS LANDING ZONE â€” SINGLE-ACCOUNT SIMULATION (PHASES 1â€“7)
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
# PHASE 5: THREAT DETECTION (GUARDDUTY & SECURITY HUB â€” COST-CONTROLLED)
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

``

---

## 6. Example Variables File (`single-file/terraform.tfvars.example`)

``hcl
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

``

---

## 7. Step-by-Step Deployment, Verification & Cleanup Commands

### Step 1: Run Phase 1 Read-Only Check in AWS CloudShell
1. Click **CloudShell (>_)** in the AWS Management Console.
2. Upload `scripts/phase1-account-prep.sh` and run:
   ``bash
   chmod +x phase1-account-prep.sh
   ./phase1-account-prep.sh ap-southeast-1
   ``
3. Confirm Account ID, Root MFA (AccountMFAEnabled = 1), and verify no forgotten NAT Gateways/EC2/RDS are running.

### Step 2: Deploy the Single-Account Landing Zone Simulation
``powershell
cd terraform-project-08-aws-landing-zone\single-file

# Copy example vars and set your alert email
Copy-Item terraform.tfvars.example terraform.tfvars

# 1. Initialize providers
terraform init

# 2. Validate syntax and formatting
terraform fmt -check
terraform validate

# 3. Preview all resources to be created
terraform plan

# 4. Deploy baseline
terraform apply
``

> **Important:** After `terraform apply`, check your `alert_email` inbox and click **Confirm subscription** in the AWS SNS confirmation email so security alarms and budget alerts are delivered!

### Step 3: Verify Compliance & Monitoring
- **CloudTrail:** Generate any console action or CLI read call, then check CloudWatch Log Group `/aws/cloudtrail/p08-lz-sim` and the S3 log bucket.
- **AWS Config:** Open **AWS Config -> Rules** in `ap-southeast-1` to see `p08-lz-sim-s3-public-read-prohibited` and `p08-lz-sim-root-account-mfa-enabled` evaluating compliance.
- **AWS Budgets:** Open **Billing and Cost Management -> Budgets** to confirm the USD 5 monthly guardrail budget.

### Step 4: Clean Up After Demo (Zero Ongoing Cost)
``powershell
terraform destroy -auto-approve
``
*(Because `force_destroy_log_bucket = true` in lab mode, Terraform automatically empties and removes the versioned log archive bucket.)*

---

## 8. Troubleshooting & Cost Guardrails

- **Error `AWSOrganizationsNotInUseException`:** Ensure `enable_organizations = false` when simulating inside a single standalone account.
- **Error `AlreadyExistsException` on AWS Config Recorder:** AWS allows only **one** Configuration Recorder per region per account. If one already exists in `ap-southeast-1`, either import it (import { to = aws_config_configuration_recorder.recorder[0] id = "..." }), delete the old test recorder, or set `enable_aws_config = false`.
- **Cost Reminder:** KMS keys cost ~USD 1/month (prorated hourly while active, scheduled for 7-day deletion upon `terraform destroy`) and AWS Config charges per recorded item. Destroy the stack when your demo completes.
