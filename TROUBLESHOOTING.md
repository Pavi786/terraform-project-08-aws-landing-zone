# Troubleshooting & Incident Runbooks – AWS Landing Zone

### Incident 1: "AccessDeniedException" when executing commands in member accounts
- **Root Cause**: An SCP at the OU or Root level is blocking the action, or the region used is not in the allowed regions list.
- **Verification**: Check CloudTrail event for `errorCode: AccessDenied` and message `User is not authorized because of a service control policy`.
- **Resolution**: Verify whether the action is permitted in the active SCP JSON. If deploying in a new region, update the `ALZ-Enforce-Region-Restriction` policy.

---

### Incident 2: S3 BucketNotEmpty error during central log teardown
- **Root Cause**: Log Archive S3 bucket has versioning enabled and CloudTrail continues streaming logs.
- **Resolution**:
  1. Stop CloudTrail logging: `aws cloudtrail stop-logging --name alz-landing-zone-org-audit-trail`
  2. Purge versioned objects and delete markers via AWS CLI or Python script.
  3. Re-run `terraform destroy`.

---

### Incident 3: Transit Gateway attachment fails with "ResourceNotFound"
- **Root Cause**: The member account has not accepted the RAM Resource Share, or RAM organization sharing is disabled.
- **Resolution**: Run `aws ram enable-sharing-with-aws-organization` from the Management account.
