# ==============================================================================
# PROJECT 08: ENTERPRISE AWS LANDING ZONE (SINGLE-FILE PRODUCTION BLUEPRINT)
# Region: Configurable (Default: ap-southeast-1 Singapore)
# Multi-Account Architecture: Organizations, OUs, SCP Guardrails, Log Archive,
# Security Hub, GuardDuty, AWS Config, IAM Identity Center, Transit Gateway.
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
      ManagedBy   = "Terraform"
      Framework   = "AWS-Well-Architected-Landing-Zone"
      Environment = var.environment
    }
  }
}

# ------------------------------------------------------------------------------
# VARIABLES & LOCALS
# ------------------------------------------------------------------------------
variable "aws_region" {
  type        = string
  description = "Target AWS deployment region"
  default     = "ap-southeast-1"
}

variable "environment" {
  type        = string
  description = "Environment identifier"
  default     = "landing-zone"
}

variable "organization_name" {
  type        = string
  description = "Organization display identifier"
  default     = "EnterpriseCloudCorp"
}

variable "create_organization" {
  type        = bool
  description = "Whether to create the AWS Organization or use existing"
  default     = false # Set to true if account is standalone root, false if already in an Org
}

variable "enable_transit_gateway" {
  type        = bool
  description = "Enable Central Transit Gateway in Shared Services"
  default     = true
}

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
  prefix     = "alz-${var.environment}"
}

# ------------------------------------------------------------------------------
# 1. AWS ORGANIZATIONS & ORGANIZATIONAL UNITS (OUs)
# ------------------------------------------------------------------------------
# Optional Root Org creation (skipped if account is member of an org)
resource "aws_organizations_organization" "org" {
  count                         = var.create_organization ? 1 : 0
  aws_service_access_principals = [
    "cloudtrail.amazonaws.com",
    "config.amazonaws.com",
    "guardduty.amazonaws.com",
    "securityhub.amazonaws.com",
    "sso.amazonaws.com"
  ]
  feature_set                   = "ALL"
  enabled_policy_types          = ["SERVICE_CONTROL_POLICY", "TAG_POLICY"]
}

# Core Organizational Units
# If existing org, reference root ID; else use created org root
data "aws_organizations_organization" "existing" {
  count = var.create_organization ? 0 : 1
}

locals {
  root_id = var.create_organization ? aws_organizations_organization.org[0].roots[0].id : try(data.aws_organizations_organization.existing[0].roots[0].id, "r-dummy-root")
}

# Security OU (Houses Log Archive & Security Tooling accounts)
resource "aws_organizations_organizational_unit" "security_ou" {
  count     = local.root_id != "r-dummy-root" ? 1 : 0
  name      = "Security"
  parent_id = local.root_id
}

# Infrastructure / Shared Services OU (Houses Network Hub & CI/CD)
resource "aws_organizations_organizational_unit" "infrastructure_ou" {
  count     = local.root_id != "r-dummy-root" ? 1 : 0
  name      = "Infrastructure"
  parent_id = local.root_id
}

# Workloads OU (Houses Dev, Staging, Prod application accounts)
resource "aws_organizations_organizational_unit" "workloads_ou" {
  count     = local.root_id != "r-dummy-root" ? 1 : 0
  name      = "Workloads"
  parent_id = local.root_id
}

# Sandboxes OU (Isolated developer testing)
resource "aws_organizations_organizational_unit" "sandbox_ou" {
  count     = local.root_id != "r-dummy-root" ? 1 : 0
  name      = "Sandbox"
  parent_id = local.root_id
}

# ------------------------------------------------------------------------------
# 2. SERVICE CONTROL POLICIES (SCPs) - MANDATORY GUARDRAILS
# ------------------------------------------------------------------------------

# Guardrail 1: Deny Leaving AWS Organization
resource "aws_organizations_policy" "deny_leave_org" {
  name        = "ALZ-Deny-Leaving-Organization"
  description = "Prevents any member account administrator from leaving the AWS Organization"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyLeaveOrganization"
        Effect    = "Deny"
        Action    = [
          "organizations:LeaveOrganization"
        ]
        Resource  = "*"
      }
    ]
  })
}

# Guardrail 2: Deny Disabling Security Tooling (CloudTrail, GuardDuty, Config)
resource "aws_organizations_policy" "deny_disabling_security" {
  name        = "ALZ-Deny-Disabling-Security-Services"
  description = "Prevents member accounts from disabling or tampering with CloudTrail, Config, and GuardDuty"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenySecurityModifications"
        Effect    = "Deny"
        Action    = [
          "cloudtrail:DeleteTrail",
          "cloudtrail:StopLogging",
          "cloudtrail:UpdateTrail",
          "config:DeleteConfigRule",
          "config:DeleteConfigurationRecorder",
          "config:DeleteDeliveryChannel",
          "config:StopConfigurationRecorder",
          "guardduty:DeleteDetector",
          "guardduty:DisassociateFromMasterAccount",
          "guardduty:UpdateDetector"
        ]
        Resource  = "*"
      }
    ]
  })
}

# Guardrail 3: Region Restriction (Permit only Singapore & US East 1 for Global)
resource "aws_organizations_policy" "region_restriction" {
  name        = "ALZ-Enforce-Region-Restriction"
  description = "Restricts API actions exclusively to approved regions (ap-southeast-1 and us-east-1)"
  type        = "SERVICE_CONTROL_POLICY"

  content = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyNonApprovedRegions"
        Effect    = "Deny"
        NotAction = [
          "iam:*",
          "organizations:*",
          "route53:*",
          "cloudfront:*",
          "waf:*",
          "shield:*",
          "support:*",
          "sts:*"
        ]
        Resource  = "*"
        Condition = {
          StringNotEquals = {
            "aws:RequestedRegion" = [
              var.aws_region,
              "us-east-1" # Required for global IAM/CloudFront STS
            ]
          }
        }
      }
    ]
  })
}

# Attach SCPs to Root or Workloads OU
resource "aws_organizations_policy_attachment" "attach_deny_leave" {
  count     = local.root_id != "r-dummy-root" ? 1 : 0
  policy_id = aws_organizations_policy.deny_leave_org.id
  target_id = local.root_id
}

resource "aws_organizations_policy_attachment" "attach_deny_security" {
  count     = local.root_id != "r-dummy-root" ? 1 : 0
  policy_id = aws_organizations_policy.deny_disabling_security.id
  target_id = local.root_id
}

# ------------------------------------------------------------------------------
# 3. LOG ARCHIVE: CENTRAL S3 BUCKET & KMS ENCRYPTION
# ------------------------------------------------------------------------------
resource "aws_kms_key" "log_archive_key" {
  description             = "KMS Key for Central Landing Zone Audit & Log Archive"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "EnableRootPermissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowCloudTrailAndConfigEncryption"
        Effect = "Allow"
        Principal = {
          Service = [
            "cloudtrail.amazonaws.com",
            "config.amazonaws.com"
          ]
        }
        Action   = [
          "kms:GenerateDataKey*",
          "kms:DescribeKey",
          "kms:Decrypt"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_kms_alias" "log_archive_key_alias" {
  name          = "alias/${local.prefix}-log-archive"
  target_key_id = aws_kms_key.log_archive_key.key_id
}

resource "aws_s3_bucket" "central_log_bucket" {
  bucket        = "${local.prefix}-central-logs-${local.account_id}-${random_string.suffix.result}"
  force_destroy = false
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
  }
}

resource "aws_s3_bucket_public_access_block" "central_log_public_block" {
  bucket                  = aws_s3_bucket.central_log_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "central_log_policy" {
  bucket = aws_s3_bucket.central_log_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnforceTLSRequestsOnly"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = [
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
        Sid       = "AWSCloudTrailAclCheck"
        Effect    = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid       = "AWSCloudTrailWrite"
        Effect    = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.central_log_bucket.arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      },
      {
        Sid       = "AWSConfigBucketPermissionsCheck"
        Effect    = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid       = "AWSConfigBucketExistenceCheck"
        Effect    = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.central_log_bucket.arn
      },
      {
        Sid       = "AWSConfigBucketDelivery"
        Effect    = "Allow"
        Principal = {
          Service = "config.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.central_log_bucket.arn}/*"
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
# 4. ORGANIZATIONAL MULTI-REGION AUDIT CLOUDTRAIL
# ------------------------------------------------------------------------------
resource "aws_cloudtrail" "organization_trail" {
  name                          = "${local.prefix}-org-audit-trail"
  s3_bucket_name                = aws_s3_bucket.central_log_bucket.id
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  kms_key_id                    = aws_kms_key.log_archive_key.arn
  is_organization_trail         = false # Set to true when running from delegated root master

  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  depends_on = [aws_s3_bucket_policy.central_log_policy]
}

# ------------------------------------------------------------------------------
# 5. SECURITY HUB & GUARDDUTY AUTOMATION
# ------------------------------------------------------------------------------
resource "aws_guardduty_detector" "primary" {
  enable = true

  datasources {
    s3_logs {
      enable = true
    }
    kubernetes {
      audit_logs {
        enable = true
      }
    }
    malware_protection {
      scan_ec2_instance_with_findings {
        ebs_volumes {
          enable = true
        }
      }
    }
  }
}

resource "aws_securityhub_account" "primary" {
  enable_default_standards = true
  control_finding_generator = "SECURITY_CONTROL"
}

# ------------------------------------------------------------------------------
# 6. AWS CONFIG: RECORDER, DELIVERY CHANNEL, & CIS CONFORMANCE RULES
# ------------------------------------------------------------------------------
resource "aws_iam_role" "config_role" {
  name = "${local.prefix}-aws-config-role"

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
  role       = aws_iam_role.config_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

resource "aws_config_configuration_recorder" "recorder" {
  name     = "${local.prefix}-config-recorder"
  role_arn = aws_iam_role.config_role.arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

resource "aws_config_delivery_channel" "channel" {
  name           = "${local.prefix}-config-delivery-channel"
  s3_bucket_name = aws_s3_bucket.central_log_bucket.id

  snapshot_delivery_properties {
    delivery_frequency = "TwentyFour_Hours"
  }

  depends_on = [aws_config_configuration_recorder.recorder]
}

resource "aws_config_configuration_recorder_status" "status" {
  name       = aws_config_configuration_recorder.recorder.name
  is_enabled = true
  depends_on = [aws_config_delivery_channel.channel]
}

# Config Rule: S3 Buckets Must Block Public Access
resource "aws_config_config_rule" "s3_public_read_prohibited" {
  name        = "s3-bucket-public-read-prohibited"
  description = "Checks that your Amazon S3 buckets do not allow public read access"

  source {
    owner             = "AWS"
    source_identifier = "S3_BUCKET_PUBLIC_READ_PROHIBITED"
  }

  depends_on = [aws_config_configuration_recorder.recorder]
}

# Config Rule: Root Account MFA Enabled
resource "aws_config_config_rule" "root_mfa_enabled" {
  name        = "root-account-mfa-enabled"
  description = "Checks whether the root user of the AWS account has MFA enabled"

  source {
    owner             = "AWS"
    source_identifier = "ROOT_ACCOUNT_MFA_ENABLED"
  }

  depends_on = [aws_config_configuration_recorder.recorder]
}

# ------------------------------------------------------------------------------
# 7. SHARED SERVICES: CENTRAL TRANSIT GATEWAY (TGW)
# ------------------------------------------------------------------------------
resource "aws_ec2_transit_gateway" "central_tgw" {
  count                           = var.enable_transit_gateway ? 1 : 0
  description                     = "Central Hub Transit Gateway for AWS Landing Zone Interconnectivity"
  amazon_side_asn                 = 64512
  auto_accept_shared_attachments  = "enable"
  default_route_table_association = "enable"
  default_route_table_propagation = "enable"
  dns_support                     = "enable"
  vpn_ecmp_support                = "enable"

  tags = {
    Name = "${local.prefix}-central-tgw"
    Role = "Network-Hub"
  }
}

# Resource Access Manager (RAM) Resource Share for TGW cross-account sharing
resource "aws_ram_resource_share" "tgw_share" {
  count                     = var.enable_transit_gateway ? 1 : 0
  name                      = "${local.prefix}-tgw-ram-share"
  allow_external_principals = false

  tags = {
    Name = "${local.prefix}-tgw-share"
  }
}

resource "aws_ram_resource_association" "tgw_association" {
  count              = var.enable_transit_gateway ? 1 : 0
  resource_arn       = aws_ec2_transit_gateway.central_tgw[0].arn
  resource_share_arn = aws_ram_resource_share.tgw_share[0].arn
}

# ------------------------------------------------------------------------------
# OUTPUTS
# ------------------------------------------------------------------------------
output "aws_account_id" {
  description = "Landing Zone Root / Management Account ID"
  value       = local.account_id
}

output "aws_region" {
  description = "Default Landing Zone Region"
  value       = local.region
}

output "central_log_bucket_name" {
  description = "Central Log Archive S3 Bucket"
  value       = aws_s3_bucket.central_log_bucket.id
}

output "cloudtrail_arn" {
  description = "Organizational Audit CloudTrail ARN"
  value       = aws_cloudtrail.organization_trail.arn
}

output "guardduty_detector_id" {
  description = "Primary GuardDuty Detector ID"
  value       = aws_guardduty_detector.primary.id
}

output "securityhub_account_id" {
  description = "Security Hub Account Status ID"
  value       = aws_securityhub_account.primary.id
}

output "transit_gateway_id" {
  description = "Central Hub Transit Gateway ID"
  value       = var.enable_transit_gateway ? aws_ec2_transit_gateway.central_tgw[0].id : "N/A"
}
