package gena

import (
	"fmt"
)

// runModules dispatches `gena modules <subcommand> [operand]`.
func (c *CLI) runModules(root, subcmd, operand string) int {
	mods, err := DiscoverModules(ModulesDir(root))
	if err != nil {
		fmt.Fprintf(c.stderr, "error: %v\n", err)
		return 1
	}

	path := StatePath(root)
	state, err := LoadState(path)
	if err != nil {
		fmt.Fprintf(c.stderr, "error: %v\n", err)
		return 1
	}

	switch subcmd {
	case "list":
		c.printModuleList(mods, state)
		return 0
	case "status":
		m, err := ResolveModule(mods, operand)
		if err != nil {
			fmt.Fprintf(c.stderr, "error: %v\n", err)
			return 1
		}
		if err := c.printModuleStatus(m, state); err != nil {
			fmt.Fprintf(c.stderr, "error: %v\n", err)
			return 1
		}
		return 0
	case "enable", "disable":
		return c.toggleModule(path, subcmd, operand, mods, state)
	default:
		fmt.Fprintf(c.stderr, "error: unknown modules subcommand %q\n\n", subcmd)
		c.printUsage()
		return 2
	}
}

func (c *CLI) printUsage() {
	fmt.Fprint(c.stderr, usageText)
}

func (c *CLI) printModuleList(mods []Module, state State) {
	nameW := len("MODULE")
	for _, m := range mods {
		if len(m.Key()) > nameW {
			nameW = len(m.Key())
		}
	}
	fmt.Fprintf(c.stdout, "%-*s  %-8s  %s\n", nameW, "MODULE", "STATE", "STATUS")
	disabled := 0
	for _, m := range mods {
		info, err := InfoFor(m)
		kind := string(KindPending)
		if err == nil {
			kind = string(info.Kind)
		}
		st := "enabled"
		if IsModuleDisabled(state, m.Key()) {
			st = "disabled"
			disabled++
		}
		fmt.Fprintf(c.stdout, "%-*s  %-8s  %s\n", nameW, m.Key(), st, kind)
	}
	fmt.Fprintf(c.stdout, "\n%d modules (%d enabled, %d disabled)\n", len(mods), len(mods)-disabled, disabled)
}

func (c *CLI) printModuleStatus(m Module, state State) error {
	info, err := InfoFor(m)
	if err != nil {
		return err
	}
	st := "enabled"
	if IsModuleDisabled(state, m.Key()) {
		st = "disabled"
	}
	fmt.Fprintf(c.stdout, "%s\n", m.Key())
	fmt.Fprintf(c.stdout, "  path      %s\n", m.Dir)
	fmt.Fprintf(c.stdout, "  state     %s\n", st)
	fmt.Fprintf(c.stdout, "  status    %s\n", info.Kind)
	fmt.Fprintf(c.stdout, "  files     main.tf=%s variables.tf=%s versions.tf=%s README.md=%s outputs.tf=%s lockfile=%s\n",
		yesno(info.HasMain), yesno(info.HasVariables), yesno(info.HasVersions),
		yesno(info.HasReadme), yesno(info.HasOutputs), yesno(info.HasLockfile))
	fmt.Fprintf(c.stdout, "  pinned    %s\n", yesno(info.PinnedProvider))
	fmt.Fprintf(c.stdout, "  reference %s\n", yesno(info.ReferenceOnly))
	return nil
}

// toggleModule implements `gena modules enable|disable` against the persisted
// registry (infra/.gena-state.json). state is the already-loaded registry; it
// is saved only when a change occurs.
func (c *CLI) toggleModule(path, op, operand string, mods []Module, state State) int {
	m, err := ResolveModule(mods, operand)
	if err != nil {
		fmt.Fprintf(c.stderr, "error: %v\n", err)
		return 1
	}

	var changed bool
	if op == "disable" {
		changed = DisableModule(&state, m.Key())
		if changed {
			fmt.Fprintf(c.stdout, "disabled module %s\n", m.Key())
		} else {
			fmt.Fprintf(c.stdout, "module %s already disabled\n", m.Key())
		}
	} else {
		changed = EnableModule(&state, m.Key())
		if changed {
			fmt.Fprintf(c.stdout, "enabled module %s\n", m.Key())
		} else {
			fmt.Fprintf(c.stdout, "module %s already enabled\n", m.Key())
		}
	}

	if changed {
		if err := SaveState(path, state); err != nil {
			fmt.Fprintf(c.stderr, "error: %v\n", err)
			return 1
		}
	}
	return 0
}
