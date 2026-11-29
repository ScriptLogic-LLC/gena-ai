package gena

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestModulesEnableDisableRoundTrip(t *testing.T) {
	root := newFixtureRepo(t)

	code, out, errOut := runCLI(root, "--repo-root", root, "modules", "disable", "bunny/pullzone-controls")
	if code != 0 {
		t.Fatalf("disable exit = %d, stderr = %s", code, errOut)
	}
	if !strings.Contains(out, "disabled module bunny/pullzone-controls") {
		t.Fatalf("disable output = %q", out)
	}

	statePath := StatePath(root)
	if _, err := os.Stat(statePath); err != nil {
		t.Fatalf("state file not created: %v", err)
	}
	b, _ := os.ReadFile(statePath)
	if !strings.Contains(string(b), "bunny/pullzone-controls") {
		t.Fatalf("state file missing module: %s", b)
	}

	_, listOut, _ := runCLI(root, "--repo-root", root, "modules", "list")
	if !strings.Contains(listOut, "3 modules (2 enabled, 1 disabled)") {
		t.Fatalf("list after disable wrong:\n%s", listOut)
	}

	_, out2, _ := runCLI(root, "--repo-root", root, "modules", "disable", "bunny/pullzone-controls")
	if !strings.Contains(out2, "already disabled") {
		t.Fatalf("idempotent disable output = %q", out2)
	}

	code, out, errOut = runCLI(root, "--repo-root", root, "modules", "enable", "bunny/pullzone-controls")
	if code != 0 {
		t.Fatalf("enable exit = %d, stderr = %s", code, errOut)
	}
	if !strings.Contains(out, "enabled module bunny/pullzone-controls") {
		t.Fatalf("enable output = %q", out)
	}

	_, listOut, _ = runCLI(root, "--repo-root", root, "modules", "list")
	if !strings.Contains(listOut, "3 modules (3 enabled, 0 disabled)") {
		t.Fatalf("list after enable wrong:\n%s", listOut)
	}

	// enable when already enabled
	_, out3, _ := runCLI(root, "--repo-root", root, "modules", "enable", "bunny/pullzone-controls")
	if !strings.Contains(out3, "already enabled") {
		t.Fatalf("idempotent enable output = %q", out3)
	}
}

func TestLeafEnableDisableRoundTrip(t *testing.T) {
	root := newFixtureRepo(t)
	leafDir := filepath.Join(root, "infra", "envs", "dev", "gcp", "billing-budget")

	if _, err := os.Stat(filepath.Join(leafDir, "terragrunt.hcl.disabled")); err != nil {
		t.Fatalf("fixture setup wrong: %v", err)
	}

	code, out, errOut := runCLI(root, "--repo-root", root, "leafs", "enable", "envs/dev/gcp/billing-budget")
	if code != 0 {
		t.Fatalf("enable exit = %d, stderr = %s", code, errOut)
	}
	if !strings.Contains(out, "enabled leaf envs/dev/gcp/billing-budget") {
		t.Fatalf("enable output = %q", out)
	}
	if _, err := os.Stat(filepath.Join(leafDir, "terragrunt.hcl")); err != nil {
		t.Fatalf("terragrunt.hcl not restored: %v", err)
	}
	if _, err := os.Stat(filepath.Join(leafDir, "terragrunt.hcl.disabled")); err == nil {
		t.Fatal("terragrunt.hcl.disabled should be gone after enable")
	}

	code, out, errOut = runCLI(root, "--repo-root", root, "leafs", "disable", "envs/dev/gcp/billing-budget")
	if code != 0 {
		t.Fatalf("disable exit = %d, stderr = %s", code, errOut)
	}
	if !strings.Contains(out, "disabled leaf envs/dev/gcp/billing-budget") {
		t.Fatalf("disable output = %q", out)
	}
	if _, err := os.Stat(filepath.Join(leafDir, "terragrunt.hcl.disabled")); err != nil {
		t.Fatalf("terragrunt.hcl.disabled not recreated: %v", err)
	}
}
