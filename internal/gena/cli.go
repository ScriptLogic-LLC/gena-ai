package gena

import (
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
)

// Version is the CLI version. Overridable at build time via
// -ldflags "-X github.com/dbath/gena-cli/internal/gena.Version=...".
var Version = "0.1.0"

const usageText = `gena — Controls-as-Code module/leaf registry

Usage:
  gena [--repo-root DIR] modules list
  gena [--repo-root DIR] modules status <cloud/name>
  gena [--repo-root DIR] modules enable <cloud/name>
  gena [--repo-root DIR] modules disable <cloud/name>
  gena [--repo-root DIR] leafs list
  gena [--repo-root DIR] leafs status <path>
  gena [--repo-root DIR] leafs enable <path>
  gena [--repo-root DIR] leafs disable <path>
  gena version
  gena help

Modules are the reusable policy library (infra/modules/<cloud>/<name>).
Leafs are the per-environment Terragrunt configs (infra/envs/**, infra/accounts/**).

Identifiers accept the canonical name or any unique suffix of it, e.g.:
  gena modules enable aws/scp-deny-baseline
  gena modules enable scp-deny-baseline
  gena leafs enable aws/scp-baseline

--repo-root defaults to the nearest ancestor of the working directory that
contains infra/modules (or a .git directory).
`

// CLI ties command dispatch to injectable output streams so it can be tested
// end-to-end without shelling out.
type CLI struct {
	stdout io.Writer
	stderr io.Writer
	getwd  func() (string, error)
}

// NewCLI returns a CLI writing to the given streams.
func NewCLI(stdout, stderr io.Writer) *CLI {
	return &CLI{stdout: stdout, stderr: stderr, getwd: os.Getwd}
}

// Run executes the CLI and returns a process exit code (0 success, 1 runtime
// error, 2 usage error).
func (c *CLI) Run(args []string) int {
	var repoRoot string
	var positional []string

	for i := 0; i < len(args); i++ {
		a := args[i]
		switch {
		case a == "--repo-root":
			if i+1 >= len(args) {
				fmt.Fprintln(c.stderr, "error: --repo-root requires a value")
				return 2
			}
			i++
			repoRoot = args[i]
		case strings.HasPrefix(a, "--repo-root="):
			repoRoot = strings.TrimPrefix(a, "--repo-root=")
		case a == "-h" || a == "--help" || a == "help":
			fmt.Fprint(c.stdout, usageText)
			return 0
		case strings.HasPrefix(a, "-"):
			fmt.Fprintf(c.stderr, "error: unknown flag %q\n", a)
			return 2
		default:
			positional = append(positional, a)
		}
	}

	if len(positional) == 0 {
		fmt.Fprint(c.stdout, usageText)
		return 0
	}

	group := positional[0]
	if group == "version" || group == "--version" {
		fmt.Fprintf(c.stdout, "gena %s\n", Version)
		return 0
	}

	root, err := c.resolveRoot(repoRoot)
	if err != nil {
		fmt.Fprintf(c.stderr, "error: %v\n", err)
		return 1
	}

	subcmd := ""
	operand := ""
	if len(positional) >= 2 {
		subcmd = positional[1]
	}
	if len(positional) >= 3 {
		operand = positional[2]
	}
	if len(positional) > 3 {
		fmt.Fprintf(c.stderr, "error: too many arguments for %q\n", group+" "+subcmd)
		return 2
	}

	switch group {
	case "modules":
		return c.runModules(root, subcmd, operand)
	case "leafs":
		return c.runLeafs(root, subcmd, operand)
	default:
		fmt.Fprintf(c.stderr, "error: unknown command %q\n\n", group)
		fmt.Fprint(c.stderr, usageText)
		return 2
	}
}

func (c *CLI) resolveRoot(flagRoot string) (string, error) {
	var root string
	if flagRoot != "" {
		var err error
		root, err = filepath.Abs(flagRoot)
		if err != nil {
			return "", fmt.Errorf("resolve --repo-root: %w", err)
		}
	} else {
		wd, err := c.getwd()
		if err != nil {
			return "", fmt.Errorf("resolve working directory: %w", err)
		}
		root, err = FindRepoRoot(wd)
		if err != nil {
			return "", err
		}
	}
	if !isRepoRoot(root) {
		return "", fmt.Errorf("%s is not a gena repository (missing infra/modules or .git); pass the repo root via --repo-root", root)
	}
	return root, nil
}

func yesno(b bool) string {
	if b {
		return "yes"
	}
	return "no"
}
