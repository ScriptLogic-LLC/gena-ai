package gena

import (
	"os"
	"path/filepath"
	"testing"
)

func TestFindRepoRoot(t *testing.T) {
	root := newFixtureRepo(t)

	t.Run("from modules dir", func(t *testing.T) {
		deep := filepath.Join(root, "infra", "modules", "aws", "scp-deny-baseline")
		if err := os.MkdirAll(deep, 0o755); err != nil {
			t.Fatal(err)
		}
		got, err := FindRepoRoot(deep)
		if err != nil {
			t.Fatalf("FindRepoRoot: %v", err)
		}
		if got != root {
			t.Fatalf("got %q, want %q", got, root)
		}
	})

	t.Run("from repo root", func(t *testing.T) {
		got, err := FindRepoRoot(root)
		if err != nil {
			t.Fatalf("FindRepoRoot: %v", err)
		}
		if got != root {
			t.Fatalf("got %q, want %q", got, root)
		}
	})

	t.Run("outside any repo", func(t *testing.T) {
		if _, err := FindRepoRoot(t.TempDir()); err == nil {
			t.Fatal("expected error outside a repo")
		}
	})
}

func TestDiscoverModules(t *testing.T) {
	root := newFixtureRepo(t)
	mods, err := DiscoverModules(ModulesDir(root))
	if err != nil {
		t.Fatalf("DiscoverModules: %v", err)
	}

	var keys []string
	for _, m := range mods {
		keys = append(keys, m.Key())
	}
	want := []string{
		"aws/scp-deny-baseline",
		"bunny/pullzone-controls",
		"gcp/billing-budget",
	}
	if len(keys) != len(want) {
		t.Fatalf("got %d modules %v, want %d %v", len(keys), keys, len(want), want)
	}
	for i := range want {
		if keys[i] != want[i] {
			t.Fatalf("module[%d] = %q, want %q (full list %v)", i, keys[i], want[i], keys)
		}
	}
}

func TestInfoFor(t *testing.T) {
	root := newFixtureRepo(t)
	mods, err := DiscoverModules(ModulesDir(root))
	if err != nil {
		t.Fatal(err)
	}
	byKey := map[string]Module{}
	for _, m := range mods {
		byKey[m.Key()] = m
	}

	validated, err := InfoFor(byKey["aws/scp-deny-baseline"])
	if err != nil {
		t.Fatal(err)
	}
	if validated.Kind != KindValidated {
		t.Errorf("aws/scp-deny-baseline kind = %s, want validated", validated.Kind)
	}
	if !validated.HasLockfile || !validated.PinnedProvider || !validated.HasOutputs {
		t.Errorf("aws/scp-deny-baseline info wrong: %+v", validated)
	}

	ref, err := InfoFor(byKey["bunny/pullzone-controls"])
	if err != nil {
		t.Fatal(err)
	}
	if ref.Kind != KindReference || !ref.ReferenceOnly {
		t.Errorf("bunny/pullzone-controls kind = %s referenceOnly=%v, want reference/true", ref.Kind, ref.ReferenceOnly)
	}
	if ref.PinnedProvider {
		t.Errorf("bunny/pullzone-controls pinned = true, want false (reference-only is unpinned)")
	}

	pending, err := InfoFor(byKey["gcp/billing-budget"])
	if err != nil {
		t.Fatal(err)
	}
	if pending.Kind != KindPending {
		t.Errorf("gcp/billing-budget kind = %s, want pending", pending.Kind)
	}
}

func TestDiscoverLeafs(t *testing.T) {
	root := newFixtureRepo(t)
	leafs, err := DiscoverLeafs(InfraDir(root))
	if err != nil {
		t.Fatalf("DiscoverLeafs: %v", err)
	}

	var paths []string
	for _, l := range leafs {
		paths = append(paths, l.Path)
	}
	want := []string{
		"accounts/aws/111122223333",
		"envs/dev/aws/scp-baseline",
		"envs/dev/bunny/pullzone-controls",
		"envs/dev/gcp/billing-budget",
	}
	if len(paths) != len(want) {
		t.Fatalf("got %d leafs %v, want %d %v", len(paths), paths, len(want), want)
	}
	for i := range want {
		if paths[i] != want[i] {
			t.Fatalf("leaf[%d] = %q, want %q (full list %v)", i, paths[i], want[i], paths)
		}
	}

	// The renamed leaf must be reported as disabled.
	var found *Leaf
	for i := range leafs {
		if leafs[i].Path == "envs/dev/gcp/billing-budget" {
			found = &leafs[i]
		}
	}
	if found == nil {
		t.Fatal("expected to discover disabled leaf envs/dev/gcp/billing-budget")
	}
	if st := LeafStateFor(*found); !st.Disabled {
		t.Errorf("envs/dev/gcp/billing-budget should be disabled, got %+v", st)
	}
}
