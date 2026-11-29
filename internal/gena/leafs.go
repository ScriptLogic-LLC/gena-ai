package gena

import (
	"fmt"
	"os"
	"path/filepath"
)

// runLeafs dispatches `gena leafs <subcommand> [operand]`.
func (c *CLI) runLeafs(root, subcmd, operand string) int {
	leafs, err := DiscoverLeafs(InfraDir(root))
	if err != nil {
		fmt.Fprintf(c.stderr, "error: %v\n", err)
		return 1
	}

	switch subcmd {
	case "list":
		c.printLeafList(leafs)
		return 0
	case "status":
		l, err := ResolveLeaf(leafs, operand)
		if err != nil {
			fmt.Fprintf(c.stderr, "error: %v\n", err)
			return 1
		}
		c.printLeafStatus(l)
		return 0
	case "enable", "disable":
		return c.toggleLeaf(subcmd, operand, leafs)
	default:
		fmt.Fprintf(c.stderr, "error: unknown leafs subcommand %q\n\n", subcmd)
		c.printUsage()
		return 2
	}
}

func (c *CLI) printLeafList(leafs []Leaf) {
	nameW := len("LEAF")
	for _, l := range leafs {
		if len(l.Path) > nameW {
			nameW = len(l.Path)
		}
	}
	fmt.Fprintf(c.stdout, "%-*s  %s\n", nameW, "LEAF", "STATE")
	disabled := 0
	for _, l := range leafs {
		st := LeafStateFor(l)
		state := "enabled"
		if st.Disabled {
			state = "disabled"
			disabled++
		}
		fmt.Fprintf(c.stdout, "%-*s  %s\n", nameW, l.Path, state)
	}
	fmt.Fprintf(c.stdout, "\n%d leafs (%d enabled, %d disabled)\n", len(leafs), len(leafs)-disabled, disabled)
}

func (c *CLI) printLeafStatus(l Leaf) {
	st := LeafStateFor(l)
	state := "enabled"
	config := "terragrunt.hcl"
	if st.Disabled {
		state = "disabled"
		config = "terragrunt.hcl.disabled"
	}
	fmt.Fprintf(c.stdout, "%s\n", l.Path)
	fmt.Fprintf(c.stdout, "  path     %s\n", l.Dir)
	fmt.Fprintf(c.stdout, "  state    %s\n", state)
	fmt.Fprintf(c.stdout, "  config   %s\n", config)
}

// toggleLeaf implements `gena leafs enable|disable` by toggling the Terragrunt
// config filename — the mechanism Terragrunt itself honors during run-all
// discovery (terragrunt.hcl <-> terragrunt.hcl.disabled).
func (c *CLI) toggleLeaf(op, operand string, leafs []Leaf) int {
	l, err := ResolveLeaf(leafs, operand)
	if err != nil {
		fmt.Fprintf(c.stderr, "error: %v\n", err)
		return 1
	}

	active := filepath.Join(l.Dir, "terragrunt.hcl")
	renamed := filepath.Join(l.Dir, "terragrunt.hcl.disabled")

	if op == "disable" {
		if fileExists(renamed) && !fileExists(active) {
			fmt.Fprintf(c.stdout, "leaf %s already disabled\n", l.Path)
			return 0
		}
		if err := os.Rename(active, renamed); err != nil {
			fmt.Fprintf(c.stderr, "error: disable leaf %s: %v\n", l.Path, err)
			return 1
		}
		fmt.Fprintf(c.stdout, "disabled leaf %s\n", l.Path)
		return 0
	}

	// enable
	if fileExists(active) && !fileExists(renamed) {
		fmt.Fprintf(c.stdout, "leaf %s already enabled\n", l.Path)
		return 0
	}
	if err := os.Rename(renamed, active); err != nil {
		fmt.Fprintf(c.stderr, "error: enable leaf %s: %v\n", l.Path, err)
		return 1
	}
	fmt.Fprintf(c.stdout, "enabled leaf %s\n", l.Path)
	return 0
}
