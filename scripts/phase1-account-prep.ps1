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
