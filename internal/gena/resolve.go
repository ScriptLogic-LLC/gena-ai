package gena

import (
	"strings"
)

// ResolveModule maps a user-supplied identifier to exactly one module.
//
// Accepted forms, in precedence order:
//   - exact "cloud/name" (e.g. "aws/scp-deny-baseline")
//   - a unique suffix of "cloud/name" (e.g. "scp-deny-baseline")
//
// Ambiguous or empty identifiers produce typed errors with the candidate list.
func ResolveModule(modules []Module, input string) (Module, error) {
	if strings.TrimSpace(input) == "" {
		return Module{}, &NotFoundError{Kind: "module", Input: input}
	}
	var matches []Module
	for _, m := range modules {
		if m.Key() == input || strings.HasSuffix(m.Key(), input) {
			matches = append(matches, m)
		}
	}
	switch len(matches) {
	case 0:
		return Module{}, &NotFoundError{Kind: "module", Input: input}
	case 1:
		return matches[0], nil
	default:
		keys := make([]string, len(matches))
		for i, m := range matches {
			keys[i] = m.Key()
		}
		return Module{}, &AmbiguousError{Kind: "module", Input: input, Matches: keys}
	}
}

// ResolveLeaf maps a user-supplied identifier to exactly one leaf.
//
// Accepted forms, in precedence order:
//   - the exact infra/-relative path (e.g. "envs/dev/aws/scp-baseline")
//   - a unique suffix of that path (e.g. "aws/scp-baseline" or "scp-baseline")
//
// Ambiguous or empty identifiers produce typed errors with the candidate list.
func ResolveLeaf(leafs []Leaf, input string) (Leaf, error) {
	if strings.TrimSpace(input) == "" {
		return Leaf{}, &NotFoundError{Kind: "leaf", Input: input}
	}
	var matches []Leaf
	for _, l := range leafs {
		if l.Path == input || strings.HasSuffix(l.Path, input) {
			matches = append(matches, l)
		}
	}
	switch len(matches) {
	case 0:
		return Leaf{}, &NotFoundError{Kind: "leaf", Input: input}
	case 1:
		return matches[0], nil
	default:
		paths := make([]string, len(matches))
		for i, l := range matches {
			paths[i] = l.Path
		}
		return Leaf{}, &AmbiguousError{Kind: "leaf", Input: input, Matches: paths}
	}
}
