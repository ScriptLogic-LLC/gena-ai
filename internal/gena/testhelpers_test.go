package gena

import (
	"os"
	"path/filepath"
	"testing"
)

// write writes content to a file under dir, creating parent directories.
func write(t *testing.T, path, content string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		t.Fatalf("mkdir %s: %v", filepath.Dir(path), err)
	}
	if err := os.WriteFile(path, []byte(content), 0o644); err != nil {
		t.Fatalf("write %s: %v", path, err)
	}
}

// moduleJSON is a tiny module content set keyed by filename.
type moduleJSON map[string]string

// newFixtureRepo builds a temp repo tree mirroring the real layout:
// infra/modules/<cloud>/<name> and infra/envs|accounts/**/terragrunt.hcl.
func newFixtureRepo(t *testing.T) string {
	t.Helper()
	root := t.TempDir()

	mkModule := func(cloud, name string, files moduleJSON) {
		dir := filepath.Join(root, "infra", "modules", cloud, name)
		for f, c := range files {
			write(t, filepath.Join(dir, f), c)
		}
	}
	mkLeaf := func(rel string, active bool) {
		name := "terragrunt.hcl"
		if !active {
			name = "terragrunt.hcl.disabled"
		}
		write(t, filepath.Join(root, "infra", rel, name), "# leaf\n")
	}

	// Modules: one validated (lockfile + pin), one reference-only, one pending.
	mkModule("aws", "scp-deny-baseline", moduleJSON{
		"main.tf":             "# deny-by-default\n",
		"variables.tf":        "variable \"org\" {}\n",
		"versions.tf":         "terraform { required_providers { aws = { source = \"hashicorp/aws\", version = \"~> 5.0\" } } }\n",
		"README.md":           "# aws/scp-deny-baseline\n",
		"outputs.tf":          "output \"arn\" { value = \"x\" }\n",
		".terraform.lock.hcl": "# lock\n",
	})
	mkModule("bunny", "pullzone-controls", moduleJSON{
		"main.tf":      "# pull zone\n",
		"variables.tf": "variable \"env\" {}\n",
		"versions.tf":  "terraform { required_providers { bunny = { source = \"BunnyWay/bunny\" } } }\n# CONTRACT: reference-only\n",
		"README.md":    "# bunny/pullzone-controls\n",
	})
	mkModule("gcp", "billing-budget", moduleJSON{
		"main.tf": "# budget\n",
	})

	// Leafs: active in envs, a disabled one, and an account leaf.
	mkLeaf(filepath.Join("envs", "dev", "aws", "scp-baseline"), true)
	mkLeaf(filepath.Join("envs", "dev", "bunny", "pullzone-controls"), true)
	mkLeaf(filepath.Join("envs", "dev", "gcp", "billing-budget"), false)
	mkLeaf(filepath.Join("accounts", "aws", "111122223333"), true)

	return root
}
