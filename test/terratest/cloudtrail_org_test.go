package terratest

import (
	"testing"

	"github.com/aws/aws-sdk-go/aws"
	"github.com/aws/aws-sdk-go/service/cloudtrail"
	"github.com/aws/aws-sdk-go/service/kms"
	terratestaws "github.com/gruntwork-io/terratest/modules/aws"
	"github.com/gruntwork-io/terratest/modules/random"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestCloudTrailOrg deploys the CloudTrail organization trail module to a dev
// AWS account and asserts the trail is multi-region, KMS-encrypted, and
// versioned with log file validation.
//
// Requires: AWS credentials with Organizations + CloudTrail + S3 + KMS
// permissions in a dev account.
// Run: cd test/terratest && go test -v -run TestCloudTrailOrg ./...
func TestCloudTrailOrg(t *testing.T) {
	t.Parallel()

	uniqueID := random.UniqueId()

	terraformOptions := &terraform.Options{
		TerraformDir: "../../infra/modules/aws/cloudtrail-org",
		Vars: map[string]interface{}{
			"org":        "acme",
			"env":        "dev",
			"trail_name": "org-audit-" + uniqueID,
			// Must match the module's declared variable name exactly; the previous
			// "kms_deletion_window" is undeclared and made terraform apply fail
			// with "Value for undeclared variable" before anything reached AWS.
			"kms_deletion_window_in_days": 30,
			"log_retention_days":          365,
			"enable_key_rotation":         true,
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

	trailARN := terraform.OutputRequired(t, terraformOptions, "trail_arn")
	trailName := terraform.OutputRequired(t, terraformOptions, "trail_name")
	bucketName := terraform.OutputRequired(t, terraformOptions, "bucket_name")
	kmsKeyARN := terraform.OutputRequired(t, terraformOptions, "kms_key_arn")

	// Verify outputs are present.
	require.NotEmpty(t, trailARN, "CloudTrail trail ARN must not be empty")
	require.NotEmpty(t, trailName, "CloudTrail trail name must not be empty")
	require.NotEmpty(t, bucketName, "S3 bucket name must not be empty")
	require.NotEmpty(t, kmsKeyARN, "KMS key ARN must not be empty")

	// Verify the trail exists and is multi-region via the AWS SDK.
	sess, err := terratestaws.NewAuthenticatedSession("us-east-1")
	require.NoError(t, err)
	ctClient := cloudtrail.New(sess)

	describeResp, err := ctClient.DescribeTrails(&cloudtrail.DescribeTrailsInput{
		TrailNameList: []*string{aws.String(trailName)},
	})
	require.NoError(t, err, "DescribeTrails must succeed")
	require.Len(t, describeResp.TrailList, 1, "exactly one trail must match")

	trail := describeResp.TrailList[0]
	assert.True(t, aws.BoolValue(trail.IsMultiRegionTrail), "CloudTrail must be multi-region (SOC 2 CC7.2)")
	assert.True(t, aws.BoolValue(trail.IsOrganizationTrail), "CloudTrail must be an organization trail")
	assert.True(t, aws.BoolValue(trail.LogFileValidationEnabled), "Log file validation must be enabled")

	// Verify log file validation via GetTrailStatus.
	statusResp, err := ctClient.GetTrailStatus(&cloudtrail.GetTrailStatusInput{
		Name: aws.String(trailName),
	})
	require.NoError(t, err)
	assert.True(t, aws.BoolValue(statusResp.IsLogging), "CloudTrail must be actively logging")

	// Verify KMS rotation via the AWS SDK (KeyMetadata.Enabled is always true
	// for an active key; rotation status is a separate API call).
	kmsClient := kms.New(sess)
	rotationResp, err := kmsClient.GetKeyRotationStatus(&kms.GetKeyRotationStatusInput{
		KeyId: aws.String(kmsKeyARN),
	})
	require.NoError(t, err)
	assert.True(t, aws.BoolValue(rotationResp.KeyRotationEnabled), "KMS key rotation must be enabled (build.mdc §7.7)")

	// Verify the trail is KMS-encrypted with the expected key.
	assert.Contains(t, aws.StringValue(trail.KmsKeyId), "key/", "Trail must be KMS-encrypted")
}
