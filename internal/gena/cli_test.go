package gena

import (
	"bytes"
	"strings"
	"testing"
)

func runCLI(root string, args ...string) (int, string, string) {
	var out, errb bytes.Buffer
	code := NewCLI(&out, &errb).Run(args)
	return code, out.String(), errb.String()
}

func TestVersion(t *testing.T) {
	code, out, _ := runCLI("", "version")
	if code != 0 {
		t.Fatalf("exit = %d", code)
	}
	if !strings.HasPrefix(out, "gena ") {
		t.Fatalf("unexpected version output %q", out)
	}
}

func TestHelp(t *testing.T) {
	code, out, _ := runCLI("", "help")
	if code != 0 {
		t.Fatalf("exit = %d", code)
	}
	for _, want := range []string{"modules list", "leafs enable", "--repo-root"} {
		if !strings.Contains(out, want) {
			t.Errorf("help missing %q", want)
		}
	}
}

func TestModulesListEndToEnd(t *testing.T) {
	root := newFixtureRepo(t)
	code, out, errOut := runCLI(root, "--repo-root", root, "modules", "list")
	if code != 0 {
		t.Fatalf("exit = %d, stderr = %s", code, errOut)
	}
	for _, want := range []string{
		"aws/scp-deny-baseline", "validated",
		"bunny/pullzone-controls", "reference",
		"gcp/billing-budget", "pending",
		"3 modules (3 enabled, 0 disabled)",
	} {
		if !strings.Contains(out, want) {
			t.Errorf("list output missing %q.\nfull:\n%s", want, out)
		}
	}
}

func TestModulesStatus(t *testing.T) {
	root := newFixtureRepo(t)
	code, out, errOut := runCLI(root, "--repo-root", root, "modules", "status", "scp-deny-baseline")
	if code != 0 {
		t.Fatalf("exit = %d, stderr = %s", code, errOut)
	}
	for _, want := range []string{"aws/scp-deny-baseline", "status    validated", "lockfile=yes"} {
		if !strings.Contains(out, want) {
			t.Errorf("status output missing %q.\nfull:\n%s", want, out)
		}
	}
}

func TestLeafsListEndToEnd(t *testing.T) {
	root := newFixtureRepo(t)
	code, out, errOut := runCLI(root, "--repo-root", root, "leafs", "list")
	if code != 0 {
		t.Fatalf("exit = %d, stderr = %s", code, errOut)
	}
	for _, want := range []string{
		"accounts/aws/111122223333",
		"envs/dev/aws/scp-baseline",
		"envs/dev/gcp/billing-budget", "disabled",
		"4 leafs (3 enabled, 1 disabled)",
	} {
		if !strings.Contains(out, want) {
			t.Errorf("leaf list missing %q.\nfull:\n%s", want, out)
		}
	}
}

func TestErrorCases(t *testing.T) {
	root := newFixtureRepo(t)

	if code, _, _ := runCLI(root, "--repo-root", root, "modules", "wat"); code != 2 {
		t.Errorf("unknown modules subcommand exit = %d, want 2", code)
	}
	if code, _, _ := runCLI(root, "--repo-root", root, "leafs", "bogus"); code != 2 {
		t.Errorf("unknown leafs subcommand exit = %d, want 2", code)
	}
	if code, _, _ := runCLI(root, "--bad-flag"); code != 2 {
		t.Errorf("unknown flag exit = %d, want 2", code)
	}
	if code, _, _ := runCLI(root, "--repo-root", root, "wat"); code != 2 {
		t.Errorf("unknown group exit = %d, want 2", code)
	}
	if code, _, _ := runCLI(root, "--repo-root", root, "modules", "status", "no/such"); code != 1 {
		t.Errorf("module not found exit = %d, want 1", code)
	}
	if code, _, _ := runCLI(root, "--repo-root", root, "leafs", "status", "no/such"); code != 1 {
		t.Errorf("leaf not found exit = %d, want 1", code)
	}
	if code, _, _ := runCLI(root, "--repo-root", root, "modules", "status"); code != 1 {
		t.Errorf("missing operand exit = %d, want 1", code)
	}
	if code, _, _ := runCLI("", "--repo-root", "/definitely/not/a/repo", "modules", "list"); code != 1 {
		t.Errorf("bad repo-root exit = %d, want 1", code)
	}
}
