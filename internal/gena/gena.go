// Package gena implements the "gena" CLI — a registry for the Controls-as-Code
// policy library. It discovers Terraform modules (infra/modules/<cloud>/<name>)
// and Terragrunt leaf configs (infra/envs/**, infra/accounts/**) and manages
// their enabled/disabled state:
//
//   - modules: enabled/disabled state lives in a git-friendly registry file
//     (infra/.gena-state.json), consumed by CI/tooling.
//   - leafs: enabled/disabled state is expressed by renaming the Terragrunt
//     config (terragrunt.hcl <-> terragrunt.hcl.disabled), which Terragrunt
//     itself honors during run-all discovery.
//
// The package deliberately uses only the Go standard library so the binary
// builds and tests hermetically (no third-party dependencies).
package gena

import (
	"fmt"
	"sort"
	"strings"
)

// Module identifies one reusable control in the policy library.
// Its canonical name is "<cloud>/<name>", e.g. "aws/scp-deny-baseline".
type Module struct {
	Cloud string
	Name  string
	Dir   string // absolute path, e.g. "<repo>/infra/modules/aws/scp-deny-baseline"
}

// Key returns the canonical "<cloud>/<name>" identity of the module.
func (m Module) Key() string { return m.Cloud + "/" + m.Name }

// ModuleKind classifies a module's readiness according to the same rules the
// bash contract suite (tests/lib/run_module.sh) enforces.
type ModuleKind string

const (
	// KindValidated marks a version-pinned module with a committed
	// .terraform.lock.hcl (build.mdc §7.3 — promoted, deterministic).
	KindValidated ModuleKind = "validated"
	// KindReference marks a reference-only module: its versions.tf asserts
	// "CONTRACT: reference-only" and it is intentionally unpinned (§7.3).
	KindReference ModuleKind = "reference"
	// KindPending marks a module that exists but has no lockfile and no
	// reference-only contract — not yet promotable.
	KindPending ModuleKind = "pending"
)

// ModuleInfo is the derived view of a module's on-disk content plus registry
// state. Separate from Module so discovery stays a pure filesystem concern.
type ModuleInfo struct {
	Module   Module
	Disabled bool       // present in the registry's disabled list
	Kind     ModuleKind // validated | reference | pending

	HasMain      bool // main.tf
	HasVariables bool // variables.tf
	HasVersions  bool // versions.tf
	HasReadme    bool // README.md
	HasOutputs   bool // outputs.tf
	HasLockfile  bool // .terraform.lock.hcl

	ReferenceOnly  bool // versions.tf asserts CONTRACT: reference-only
	PinnedProvider bool // versions.tf carries a provider source + version
}

// Leaf identifies one Terragrunt leaf config. Path is relative to infra/,
// e.g. "envs/dev/aws/scp-baseline" or "accounts/aws/111122223333".
type Leaf struct {
	Dir  string // absolute directory containing the terragrunt config
	Path string // relative to infra/
}

// Key returns the infra/-relative path; the canonical leaf identity.
func (l Leaf) Key() string { return l.Path }

// LeafState records the Terragrunt config filename present in a leaf.
type LeafState struct {
	Active   bool // terragrunt.hcl present (leaf participates in run-all)
	Renamed  bool // terragrunt.hcl.disabled present (leaf excluded by rename)
	Disabled bool // convenience: renamed && !active
}

// NotFoundError indicates an identifier matched no module/leaf.
type NotFoundError struct {
	Kind  string // "module" | "leaf"
	Input string
}

func (e *NotFoundError) Error() string {
	return fmt.Sprintf("%s %q not found", e.Kind, e.Input)
}

// AmbiguousError indicates an identifier matched more than one candidate.
type AmbiguousError struct {
	Kind    string // "module" | "leaf"
	Input   string
	Matches []string
}

func (e *AmbiguousError) Error() string {
	sort.Strings(e.Matches)
	return fmt.Sprintf("%s %q is ambiguous; matches: %s",
		e.Kind, e.Input, strings.Join(e.Matches, ", "))
}
