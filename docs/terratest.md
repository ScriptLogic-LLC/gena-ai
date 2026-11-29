# Terratest — Integration Tests for Critical Controls (build.mdc §6)

**Terratest** is a Go test framework that deploys **real** Terraform modules to a
dev AWS account and asserts the expected outcomes. These tests are **advisory**
(`TG_JUDGE_TERRATEST`) — they never gate the pipeline, but provide end-to-end
validation that the HCL controls actually work.

## Test Suite (3 tests)

| Test | Module | What it Validates | Run |
|------|--------|-------------------|-----|
| `TestSCPDenyBaseline` | `aws/scp-deny-baseline` | SCP contains deny actions, no FullAWSAccess | `go test -v -run TestSCPDenyBaseline ./...` |
| `TestCloudTrailOrg` | `aws/cloudtrail-org` | Multi-region org trail, KMS-encrypted, log file validation | `go test -v -run TestCloudTrailOrg ./...` |
| `TestIdentityOIDC` | `aws/identity-oidc` | Read role always exists; write role off by default; OIDC provider exists | `go test -v -run TestIdentityOIDC ./...` |

## Prerequisites

1. **AWS dev account** — never run against prod. The tests create real SCP,
   IAM roles, CloudTrail trails, S3 buckets, and KMS keys.

2. **Credentials** — one of:
   - OIDC role for the CI runner (recommended), or
   - `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` in the CI environment

3. **Permissions** on the dev account:
   - `organizations:*` (for SCP)
   - `iam:*` (for roles + policies)
   - `cloudtrail:*` (for trail creation)
   - `s3:*` (for bucket + versioning)
   - `kms:*` (for key creation + rotation)

4. **Local test run**:
   ```bash
   export AWS_PROFILE=dev-admin
   export AWS_DEFAULT_REGION=us-east-1
   cd test/terratest && go test -v -run TestSCPDenyBaseline ./...
   ```

## Test Details

### TestSCPDenyBaseline
- Deploys `modules/aws/scp-deny-baseline` with `deny_actions = [iam:*, organizations:LeaveOrganization, ...]`
- Asserts the rendered SCP JSON contains `iam:*` and `sts:*`
- Asserts the SCP does **not** contain `FullAWSAccess` (build.mdc §10 anti-pattern)
- **Cleanup**: `terraform destroy` runs automatically via `defer`

### TestCloudTrailOrg
- Deploys `modules/aws/cloudtrail-org` with `enable_key_rotation = true`
- Asserts the trail is `is_multi_region_trail = true` and `is_organization_trail = true`
- Asserts `log_file_validation_enabled = true`
- Asserts KMS key rotation is enabled via `kms.GetKeyRotationStatus`
- Asserts the trail S3 bucket is KMS-encrypted with the expected key
- **Cleanup**: `terraform destroy` runs automatically via `defer`

### TestIdentityOIDC
- Deploys `modules/aws/identity-oidc` with `enable_elevated_role = false`
- Asserts the read-only (triagero) role ARN is present
- Asserts the write (apply) role ARN is **empty** when elevated is off
- Asserts the OIDC provider ARN is present (keyless identity)
- **Cleanup**: `terraform destroy` runs automatically via `defer`

## Adding a New Terratest

1. Create `test/terratest/<name>_test.go` following the pattern of the existing 3 tests
2. Set `terraformOptions.TerraformDir` to `../../infra/modules/<cloud>/<name>`
3. Set the `Vars` map to match the module's input variables
4. Add `terraform.OutputRequired` / `terraform.Output` calls for the outputs you want to assert
5. Add `terraform.Destroy(t, terraformOptions)` in a `defer`
6. Run `go test -v -run Test<Name> ./...`
7. Enable via CI: `TG_JUDGE_TERRATEST=true`

## CI Integration

Enable with:
```text
TG_JUDGE_TERRATEST=true
```

The test job prints:
```
## Integration judge: Terratest (ADVISORY — needs AWS dev creds)
Requires AWS dev credentials (OIDC or AWS_* env). See docs/terratest.md.
```

Output is captured in `reports/terratest.out` (artifact, 7-day retention).
Failures appear in the job log but **do not block** the pipeline.

## Notes

- Terratest uses `terraform destroy` in a `defer` hook, but if the run fails
  part-way the resources may be left in a partially-deleted state. The dev admin
  should periodically `cd test/terratest && terraform destroy` to clean up.
- The tests are idempotent via `random.UniqueId()` — parallel runs use unique
  suffixes to avoid state collisions.
- Do **not** enable `TG_JUDGE_TERRATEST` until a dev AWS account with the
  required permissions is provisioned.