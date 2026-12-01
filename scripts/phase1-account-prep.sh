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
