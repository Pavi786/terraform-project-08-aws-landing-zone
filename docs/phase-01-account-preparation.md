# Phase 1 – AWS Account Preparation (Read-Only Check)

> **Safety Guarantee:** Every command in this phase is **100% read-only** (`get-*`, `list-*`, `describe-*`). It creates **nothing**, modifies **nothing**, and costs **$0.00**.

---

## Option A: Run in AWS CloudShell (Fastest — Zero Setup)

1. In the **AWS Management Console**, look at the bottom-left toolbar (next to Feedback) or top navigation bar and click the **CloudShell (`>_`)** icon.
2. Wait ~15 seconds for the CloudShell bash prompt to load.
3. Run each check below step-by-step, **or** upload/paste [`scripts/phase1-account-prep.sh`](../scripts/phase1-account-prep.sh).

---

## Step-by-Step Verification Commands (CloudShell / Bash)

### 1. Check Who You Are & Which Account You're In
```bash
aws sts get-caller-identity
```
- **What to check:**
  - Verify `Account` matches your expected AWS Account ID (e.g., `352458843311`).
  - Check `Arn`:
    - If it ends in `:root`, you are logged in as the **Root user**. Best practice for a Landing Zone is to create an **IAM Admin user / IAM Identity Center user** with MFA and avoid daily work as Root.

### 2. Check Default Region & Enabled Regions
```bash
echo "Current CLI Region: ${AWS_REGION:-$(aws configure get region)}"
aws ec2 describe-regions --query "Regions[*].[RegionName,OptInStatus]" --output table
```
- Confirm your target Landing Zone region (e.g., `ap-southeast-1` Singapore or `ap-south-1` Mumbai).

### 3. Check IAM Security Posture (Root MFA & Users)
```bash
aws iam get-account-summary --query "SummaryMap.{AccountMFAEnabled:AccountMFAEnabled,Users:Users,Roles:Roles,AccessKeysPerUserQuota:AccessKeysPerUserQuota}" --output table
aws iam list-users --query "Users[*].[UserName,CreateDate]" --output table
```
- **Critical Security Check:** `AccountMFAEnabled` MUST be `1`. If it is `0`, enable MFA on the Root account immediately in **IAM -> Dashboard**.

### 4. Check Existing Budgets & Billing Alerts (FinOps)
```bash
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws budgets describe-budgets --account-id "$ACCOUNT_ID" --output table 2>/dev/null || echo "No budgets configured yet (or missing budgets:ViewBudget permission)."
```
- If empty, Phase 6 will set up a zero-surprise `$5/month` budget alert.

### 5. Inventory Existing Resources (Avoid Conflicts & Surprise Bills)
Run these read-only checks in your target region (replace `ap-southeast-1` with `ap-south-1` if inspecting Mumbai):

```bash
TARGET_REGION="ap-southeast-1"

echo "=== S3 Buckets (Global) ==="
aws s3api list-buckets --query "Buckets[*].[Name,CreationDate]" --output table

echo "=== VPCs in $TARGET_REGION ==="
aws ec2 describe-vpcs --region "$TARGET_REGION" --query "Vpcs[*].[VpcId,CidrBlock,IsDefault]" --output table

echo "=== Running/Stopped EC2 Instances in $TARGET_REGION ==="
aws ec2 describe-instances --region "$TARGET_REGION" --query "Reservations[*].Instances[*].[InstanceId,InstanceType,State.Name,Tags[?Key=='Name'].Value|[0]]" --output table

echo "=== NAT Gateways & Elastic IPs (Hourly Cost!) in $TARGET_REGION ==="
aws ec2 describe-nat-gateways --region "$TARGET_REGION" --query "NatGateways[*].[NatGatewayId,State]" --output table
aws ec2 describe-addresses --region "$TARGET_REGION" --query "Addresses[*].[PublicIp,AssociationId]" --output table

echo "=== RDS Databases in $TARGET_REGION ==="
aws rds describe-db-instances --region "$TARGET_REGION" --query "DBInstances[*].[DBInstanceIdentifier,DBInstanceClass,DBInstanceStatus]" --output table

echo "=== Load Balancers in $TARGET_REGION ==="
aws elbv2 describe-load-balancers --region "$TARGET_REGION" --query "LoadBalancers[*].[LoadBalancerName,Type,State.Code]" --output table
```

### 6. Check Existing Landing Zone / Security Services (Before Enabling)
```bash
TARGET_REGION="ap-southeast-1"

echo "=== AWS Organizations ==="
aws organizations describe-organization 2>/dev/null || echo "Standalone account (not in an AWS Organization)"

echo "=== CloudTrail Trails ==="
aws cloudtrail describe-trails --region "$TARGET_REGION" --query "trailList[*].[Name,S3BucketName,IsMultiRegionTrail]" --output table

echo "=== AWS Config Recorders ==="
aws configservice describe-configuration-recorders --region "$TARGET_REGION" --output table

echo "=== GuardDuty Detectors ==="
aws guardduty list-detectors --region "$TARGET_REGION" --output table

echo "=== Security Hub Status ==="
aws securityhub describe-hub --region "$TARGET_REGION" 2>/dev/null || echo "Security Hub is NOT enabled yet"
```

---

## Option B: Run Locally via PowerShell (If AWS CLI v2 Is Installed)
Run the included PowerShell audit script:
```powershell
.\scripts\phase1-account-prep.ps1 -Region ap-southeast-1
```

---

## Phase 1 Exit Checklist (Before Moving to Phase 2)
- [ ] Confirmed correct AWS Account ID (`352458843311`).
- [ ] Root MFA is enabled (`AccountMFAEnabled = 1`).
- [ ] Decided whether to work from an IAM Admin user rather than Root.
- [ ] Target region chosen (`ap-southeast-1` or `ap-south-1`).
- [ ] Verified no leftover paid resources (NAT Gateways, ALBs, RDS, EC2) are running from previous labs.
- [ ] Noted existing S3 buckets (e.g., `cloudflow-web-pavithran-2026`, `my-tf-test-bucket-11-09` in `ap-south-1`).
