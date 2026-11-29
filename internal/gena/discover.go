package gena

import (
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// infraModulesPath is the path, relative to the repo root, of the policy
// library (build.mdc §4). Module entries live directly under it.
// (var rather than const: filepath.Join is not a constant expression.)
var infraModulesPath = filepath.Join("infra", "modules")

// FindRepoRoot walks upward from start (made absolute) until it finds a
// directory that looks like the repository root: it contains an infra/modules
// directory or a .git directory. It returns an error if neither is found
// before the filesystem root.
func FindRepoRoot(start string) (string, error) {
	dir, err := filepath.Abs(start)
	if err != nil {
		return "", fmt.Errorf("resolve working directory: %w", err)
	}
	for {
		if isRepoRoot(dir) {
			return dir, nil
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			break
		}
		dir = parent
	}
	return "", fmt.Errorf("not inside a gena repository (no infra/modules or .git found above %q); pass --repo-root", start)
}

// isRepoRoot reports whether dir is the repo root.
func isRepoRoot(dir string) bool {
	if st, err := os.Stat(filepath.Join(dir, infraModulesPath)); err == nil && st.IsDir() {
		return true
	}
	if st, err := os.Stat(filepath.Join(dir, ".git")); err == nil && st.IsDir() {
		return true
	}
	return false
}

// ModulesDir returns the absolute policy-library path for a repo root.
func ModulesDir(repoRoot string) string {
	return filepath.Join(repoRoot, infraModulesPath)
}

// InfraDir returns the absolute infra/ path for a repo root.
func InfraDir(repoRoot string) string {
	return filepath.Join(repoRoot, "infra")
}

// DiscoverModules returns every module under infra/modules/<cloud>/<name>,
// sorted by "<cloud>/<name>". Only directories exactly two levels deep are
// considered modules; hidden entries (".terraform", ".DS_Store", …) are
// ignored.
func DiscoverModules(modulesDir string) ([]Module, error) {
	clouds, err := readSubdirs(modulesDir)
	if err != nil {
		return nil, err
	}
	var mods []Module
	for _, cloud := range clouds {
		names, err := readSubdirs(filepath.Join(modulesDir, cloud))
		if err != nil {
			return nil, err
		}
		for _, name := range names {
			mods = append(mods, Module{
				Cloud: cloud,
				Name:  name,
				Dir:   filepath.Join(modulesDir, cloud, name),
			})
		}
	}
	sort.Slice(mods, func(i, j int) bool { return mods[i].Key() < mods[j].Key() })
	return mods, nil
}

// readSubdirs lists the immediate subdirectories of dir (skipping hidden
// entries). A missing dir yields an empty result, not an error, so discovery
// is tolerant of partial checkouts.
func readSubdirs(dir string) ([]string, error) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		if os.IsNotExist(err) {
			return nil, nil
		}
		return nil, fmt.Errorf("read %s: %w", dir, err)
	}
	var out []string
	for _, e := range entries {
		if !e.IsDir() || strings.HasPrefix(e.Name(), ".") {
			continue
		}
		out = append(out, e.Name())
	}
	sort.Strings(out)
	return out, nil
}

// DiscoverLeafs returns every Terragrunt leaf config under infra/envs/** and
// infra/accounts/**. A leaf is any directory that contains a "terragrunt.hcl"
// (active) or "terragrunt.hcl.disabled" (renamed/disabled) file; cache and
// hidden directories (.terragrunt-cache, .terraform, …) are skipped. Leaves
// are sorted by their infra/-relative path.
func DiscoverLeafs(infraDir string) ([]Leaf, error) {
	type acc struct {
		dir     string
		rel     string
		active  bool
		renamed bool
	}
	found := make(map[string]*acc)

	for _, base := range []string{"envs", "accounts"} {
		root := filepath.Join(infraDir, base)
		if st, err := os.Stat(root); err != nil || !st.IsDir() {
			continue
		}
		err := filepath.WalkDir(root, func(p string, d fs.DirEntry, err error) error {
			if err != nil {
				return err
			}
			if d.IsDir() {
				if p != root && strings.HasPrefix(d.Name(), ".") {
					return filepath.SkipDir
				}
				return nil
			}
			name := d.Name()
			if name != "terragrunt.hcl" && name != "terragrunt.hcl.disabled" {
				return nil
			}
			dir := filepath.Dir(p)
			a := found[dir]
			if a == nil {
				rel, rerr := filepath.Rel(infraDir, dir)
				if rerr != nil {
					rel = dir
				}
				a = &acc{dir: dir, rel: rel}
				found[dir] = a
			}
			if name == "terragrunt.hcl" {
				a.active = true
			} else {
				a.renamed = true
			}
			return nil
		})
		if err != nil {
			return nil, fmt.Errorf("walk %s: %w", root, err)
		}
	}

	dirs := make([]string, 0, len(found))
	for dir := range found {
		dirs = append(dirs, dir)
	}
	sort.Slice(dirs, func(i, j int) bool { return found[dirs[i]].rel < found[dirs[j]].rel })

	leafs := make([]Leaf, 0, len(dirs))
	for _, dir := range dirs {
		leafs = append(leafs, Leaf{Dir: dir, Path: found[dir].rel})
	}
	return leafs, nil
}

// LeafStateFor inspects a leaf directory and reports which Terragrunt config
// filenames are present.
func LeafStateFor(l Leaf) LeafState {
	active := fileExists(filepath.Join(l.Dir, "terragrunt.hcl"))
	renamed := fileExists(filepath.Join(l.Dir, "terragrunt.hcl.disabled"))
	return LeafState{
		Active:   active,
		Renamed:  renamed,
		Disabled: renamed && !active,
	}
}

// fileExists reports whether path exists and is a regular file.
func fileExists(path string) bool {
	st, err := os.Stat(path)
	return err == nil && !st.IsDir()
}

// InfoFor derives ModuleInfo (presence, kind, pin state) for a module from its
// directory. This is a pure read; it does not mutate anything.
func InfoFor(m Module) (ModuleInfo, error) {
	info := ModuleInfo{Module: m}
	info.HasMain = fileExists(filepath.Join(m.Dir, "main.tf"))
	info.HasVariables = fileExists(filepath.Join(m.Dir, "variables.tf"))
	info.HasVersions = fileExists(filepath.Join(m.Dir, "versions.tf"))
	info.HasReadme = fileExists(filepath.Join(m.Dir, "README.md"))
	info.HasOutputs = fileExists(filepath.Join(m.Dir, "outputs.tf"))
	info.HasLockfile = fileExists(filepath.Join(m.Dir, ".terraform.lock.hcl"))

	if info.HasVersions {
		b, err := os.ReadFile(filepath.Join(m.Dir, "versions.tf"))
		if err != nil {
			return info, fmt.Errorf("read %s/versions.tf: %w", m.Key(), err)
		}
		content := string(b)
		info.ReferenceOnly = strings.Contains(content, "CONTRACT: reference-only")
		// Mirror tests/lib/run_module.sh: reference-only modules are
		// short-circuited before the pin check, so they are never "pinned".
		// Otherwise a provider source plus any version constraint marks pinned.
		info.PinnedProvider = !info.ReferenceOnly &&
			strings.Contains(content, "source") && strings.Contains(content, "version")
	}

	switch {
	case info.ReferenceOnly:
		info.Kind = KindReference
	case info.HasLockfile:
		info.Kind = KindValidated
	default:
		info.Kind = KindPending
	}
	return info, nil
}
