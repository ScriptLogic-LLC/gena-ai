package terratest

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/random"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestSCPDenyBaseline deploys the SCP deny baseline module to a dev AWS
// account and asserts the deny policy contains the expected fail-closed
// actions and does NOT re-grant FullAWSAccess.
//
// Requires: AWS credentials with Organizations permissions in a dev account.
// Run: cd test/terratest && go test -v -run TestSCPDenyBaseline ./...
func TestSCPDenyBaseline(t *testing.T) {
	t.Parallel()

	// Use a unique suffix to avoid collisions between parallel test runs.
	uniqueID := random.UniqueId()

	terraformOptions := &terraform.Options{
		// The path to the example folder where the terraform code lives.
		TerraformDir: "../../infra/modules/aws/scp-deny-baseline",
		Vars: map[string]interface{}{
			"org":         "acme",
			"env":         "dev",
			"policy_name": "scp-deny-" + uniqueID,
			"deny_actions": []string{
				"iam:*",
				"organizations:LeaveOrganization",
				"organizations:DeleteOrganization",
				"organizations:RemoveAccountFromOrganization",
				"kms:ScheduleKeyDeletion",
				"kms:DisableKey",
				"cloudtrail:StopLogging",
				"cloudtrail:DeleteTrail",
				"config:DeleteConfigurationRecorder",
				"logs:DeleteLogGroup",
				"s3:DeleteBucket",
				"sts:*",
			},
			"target_ids": []string{},
			"mandatory_tags": map[string]string{
				"owner":               "platform-engineering",
				"cost-center":         "0123",
				"data-classification": "internal",
				"compliance":          "soc2",
			},
		},
		EnvVars: map[string]string{
			"AWS_DEFAULT_REGION": "us-east-1",
		},
	}

	// At the end of the test, run `terraform destroy` to clean up resources.
	defer terraform.Destroy(t, terraformOptions)

	// Run `terraform init` and `terraform apply`.
	terraform.InitAndApply(t, terraformOptions)

	// Run `terraform output` to get the values of outputs.
	policyID := terraform.OutputRequired(t, terraformOptions, "policy_id")
	policyDocument := terraform.OutputRequired(t, terraformOptions, "policy_document")

	// Verify the policy was created.
	require.NotEmpty(t, policyID, "SCP policy ID must not be empty")

	// Verify the deny baseline denies iam:*
	assert.Contains(t, policyDocument, "iam:*", "SCP must deny iam:* actions (fail-closed baseline)")

	// Verify the deny baseline denies sts:*
	assert.Contains(t, policyDocument, "sts:*", "SCP must deny sts:* actions (fail-closed baseline)")

	// Verify the policy does NOT re-grant FullAWSAccess.
	assert.NotContains(t, policyDocument, "FullAWSAccess", "SCP must not re-grant FullAWSAccess (build.mdc §10)")
}
