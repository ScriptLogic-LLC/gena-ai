package terratest

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestIdentityOIDC deploys the identity-oidc module with the elevated write
// role disabled (default) and asserts the read-only role exists while the
// write role does not — enforcing the read-default invariant.
//
// Requires: AWS credentials with IAM + OIDC permissions in a dev account.
// Run: cd test/terratest && go test -v -run TestIdentityOIDC ./...
func TestIdentityOIDC(t *testing.T) {
	t.Parallel()

	terraformOptions := &terraform.Options{
		TerraformDir: "../../infra/modules/aws/identity-oidc",
		Vars: map[string]interface{}{
			"org":                  "acme",
			"env":                  "dev",
			"github_org":           "acme",
			"github_repo":          "infra",
			"enable_elevated_role": false,
			"max_session_duration": 3600,
			"write_policy_arns":    []string{},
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

	defer terraform.Destroy(t, terraformOptions)

	terraform.InitAndApply(t, terraformOptions)

	// write_role_arn is `one(aws_iam_role.write[*].arn)` — an empty string
	// (not null) when enable_elevated_role = false, because one() returns
	// null for an empty set and Terraform renders it as "" in output.
	readRoleARN := terraform.OutputRequired(t, terraformOptions, "read_role_arn")
	writeRoleARN := terraform.Output(t, terraformOptions, "write_role_arn")
	oidcProviderARN := terraform.OutputRequired(t, terraformOptions, "oidc_provider_arn")

	// Read role must always exist (standing read identity).
	require.NotEmpty(t, readRoleARN, "Read role must always exist (read-default invariant)")

	// Write role must NOT exist when enable_elevated_role = false.
	assert.Empty(t, writeRoleARN, "Write role must NOT exist when elevated role is disabled")

	// OIDC provider must exist (keyless identity).
	require.NotEmpty(t, oidcProviderARN, "OIDC provider must exist (keyless identity, build.mdc §3.2)")
}
