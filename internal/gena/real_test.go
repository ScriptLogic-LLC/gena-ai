package gena

import (
	"strings"
	"testing"
)

// TestRealRepoDiscovery ties discovery to the actual repository layout. It is
// skipped when the test process is not run from inside a checkout so the suite
// stays hermetic elsewhere. It guards against silent regressions in how the
// real infra/modules tree is scanned.
func TestRealRepoDiscovery(t *testing.T) {
	root, err := FindRepoRoot(".")
	if err != nil {
		t.Skipf("not inside a repository: %v", err)
	}

	mods, err := DiscoverModules(ModulesDir(root))
	if err != nil {
		t.Fatal(err)
	}
	if len(mods) == 0 {
		t.Fatal("expected non-empty module inventory from real repo")
	}

	byKey := map[string]Module{}
	for _, m := range mods {
		byKey[m.Key()] = m
	}

	for _, want := range []string{
		"aws/scp-deny-baseline",
		"bunny/pullzone-controls",
		"gcp/org-policy-baseline",
	} {
		if _, ok := byKey[want]; !ok {
			t.Errorf("real repo module %q not discovered", want)
		}
	}

	info, err := InfoFor(byKey["bunny/pullzone-controls"])
	if err != nil {
		t.Fatal(err)
	}
	// The former reference-only trio was promoted to validated (pinned + lockfile).
	if info.Kind != KindValidated || !info.HasLockfile {
		t.Errorf("bunny/pullzone-controls kind = %s lockfile=%v, want validated/true", info.Kind, info.HasLockfile)
	}
	if strings.Contains(info.Module.Dir, "internal/gena") {
		t.Errorf("suspicious module dir %q", info.Module.Dir)
	}
}
