package gena

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestLoadStateMissing(t *testing.T) {
	s, err := LoadState(filepath.Join(t.TempDir(), "nope.json"))
	if err != nil {
		t.Fatalf("LoadState missing file: %v", err)
	}
	if s.Version != 1 {
		t.Errorf("default version = %d, want 1", s.Version)
	}
	if len(s.DisabledModules) != 0 {
		t.Errorf("default disabled modules = %v, want empty", s.DisabledModules)
	}
}

func TestStateRoundTrip(t *testing.T) {
	path := filepath.Join(t.TempDir(), "infra", ".gena-state.json")
	s := State{Version: 1, DisabledModules: []string{"gcp/billing-budget", "aws/scp-deny-baseline"}}
	if err := SaveState(path, s); err != nil {
		t.Fatalf("SaveState: %v", err)
	}

	got, err := LoadState(path)
	if err != nil {
		t.Fatalf("LoadState: %v", err)
	}
	if len(got.DisabledModules) != 2 {
		t.Fatalf("round-trip disabled = %v", got.DisabledModules)
	}
	// Sorted deterministically.
	if got.DisabledModules[0] != "aws/scp-deny-baseline" || got.DisabledModules[1] != "gcp/billing-budget" {
		t.Fatalf("disabled not sorted: %v", got.DisabledModules)
	}

	// Output is stable JSON with a trailing newline.
	b, _ := os.ReadFile(path)
	if !strings.HasSuffix(string(b), "\n") {
		t.Error("state file missing trailing newline")
	}
	if !strings.Contains(string(b), `"disabled_modules"`) {
		t.Errorf("state file missing disabled_modules key: %s", b)
	}
}

func TestEnableDisableModule(t *testing.T) {
	s := DefaultState()

	if DisableModule(&s, "aws/scp-deny-baseline") != true {
		t.Error("first disable should change state")
	}
	if DisableModule(&s, "aws/scp-deny-baseline") != false {
		t.Error("second disable should be a no-op")
	}
	if !IsModuleDisabled(s, "aws/scp-deny-baseline") {
		t.Error("module should be disabled")
	}

	if EnableModule(&s, "aws/scp-deny-baseline") != true {
		t.Error("first enable should change state")
	}
	if EnableModule(&s, "aws/scp-deny-baseline") != false {
		t.Error("second enable should be a no-op")
	}
	if IsModuleDisabled(s, "aws/scp-deny-baseline") {
		t.Error("module should be enabled after enable")
	}
}

func TestLoadStateCorrupt(t *testing.T) {
	path := filepath.Join(t.TempDir(), "state.json")
	if err := os.WriteFile(path, []byte("{not json"), 0o644); err != nil {
		t.Fatal(err)
	}
	if _, err := LoadState(path); err == nil {
		t.Fatal("expected error loading corrupt state")
	}
}
