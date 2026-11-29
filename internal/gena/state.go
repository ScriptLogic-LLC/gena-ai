package gena

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sort"
)

// stateFileRel is the registry path, relative to infra/, that records disabled
// modules. It is committed to git so toggling a module is a reviewable change.
const stateFileRel = ".gena-state.json"

// State is the persisted registry of disabled modules. Leaf enable/disable is
// expressed on disk (terragrunt.hcl rename) rather than in this file.
type State struct {
	Version         int      `json:"version"`
	DisabledModules []string `json:"disabled_modules"`
}

// DefaultState returns an empty registry at the current version.
func DefaultState() State {
	return State{Version: 1, DisabledModules: []string{}}
}

// StatePath returns the registry path for a repo root.
func StatePath(repoRoot string) string {
	return filepath.Join(InfraDir(repoRoot), stateFileRel)
}

// LoadState reads the registry from path. A missing file yields the default
// empty state (that is not an error). Corrupt or unreadable files are errors.
func LoadState(path string) (State, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		if os.IsNotExist(err) {
			return DefaultState(), nil
		}
		return State{}, fmt.Errorf("read state %s: %w", path, err)
	}
	var s State
	if err := json.Unmarshal(b, &s); err != nil {
		return State{}, fmt.Errorf("parse state %s: %w", path, err)
	}
	s.normalize()
	return s, nil
}

// normalize canonicalizes a loaded state (dedupe + sort + non-nil slices).
func (s *State) normalize() {
	if s.Version <= 0 {
		s.Version = 1
	}
	s.DisabledModules = uniqSorted(s.DisabledModules)
	if s.DisabledModules == nil {
		s.DisabledModules = []string{}
	}
}

// SaveState writes the registry atomically (temp file + rename) and creates the
// parent directory if needed. Output is deterministic: sorted keys, two-space
// indent, trailing newline.
func SaveState(path string, s State) error {
	s.normalize()
	b, err := json.MarshalIndent(s, "", "  ")
	if err != nil {
		return fmt.Errorf("encode state: %w", err)
	}
	b = append(b, '\n')

	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return fmt.Errorf("create state dir %s: %w", dir, err)
	}
	tmp, err := os.CreateTemp(dir, ".gena-state-*.json.tmp")
	if err != nil {
		return fmt.Errorf("create temp state: %w", err)
	}
	tmpName := tmp.Name()
	defer os.Remove(tmpName) // no-op after successful rename

	if _, err := tmp.Write(b); err != nil {
		tmp.Close()
		return fmt.Errorf("write state: %w", err)
	}
	if err := tmp.Close(); err != nil {
		return fmt.Errorf("close state: %w", err)
	}
	if err := os.Rename(tmpName, path); err != nil {
		return fmt.Errorf("commit state %s: %w", path, err)
	}
	return nil
}

// DisableModule adds key to the disabled set. It reports whether the state
// changed (false when the module was already disabled).
func DisableModule(s *State, key string) bool {
	if s == nil {
		return false
	}
	if contains(s.DisabledModules, key) {
		return false
	}
	s.DisabledModules = append(s.DisabledModules, key)
	s.normalize()
	return true
}

// EnableModule removes key from the disabled set. It reports whether the state
// changed (false when the module was already enabled).
func EnableModule(s *State, key string) bool {
	if s == nil {
		return false
	}
	idx := indexOf(s.DisabledModules, key)
	if idx < 0 {
		return false
	}
	s.DisabledModules = append(s.DisabledModules[:idx], s.DisabledModules[idx+1:]...)
	s.normalize()
	return true
}

// IsModuleDisabled reports whether key is present in the disabled set.
func IsModuleDisabled(s State, key string) bool {
	return contains(s.DisabledModules, key)
}

func contains(list []string, v string) bool {
	return indexOf(list, v) >= 0
}

func indexOf(list []string, v string) int {
	for i, x := range list {
		if x == v {
			return i
		}
	}
	return -1
}

func uniqSorted(in []string) []string {
	if len(in) == 0 {
		return []string{}
	}
	set := make(map[string]struct{}, len(in))
	for _, v := range in {
		set[v] = struct{}{}
	}
	out := make([]string, 0, len(set))
	for v := range set {
		out = append(out, v)
	}
	sort.Strings(out)
	return out
}
