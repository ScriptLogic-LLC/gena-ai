package gena

import (
	"errors"
	"testing"
)

func testModules() []Module {
	return []Module{
		{Cloud: "aws", Name: "scp-deny-baseline", Dir: "/x/aws/scp-deny-baseline"},
		{Cloud: "aws", Name: "s3-public-access", Dir: "/x/aws/s3-public-access"},
		{Cloud: "bunny", Name: "pullzone-controls", Dir: "/x/bunny/pullzone-controls"},
	}
}

func TestResolveModuleExact(t *testing.T) {
	m, err := ResolveModule(testModules(), "aws/scp-deny-baseline")
	if err != nil {
		t.Fatal(err)
	}
	if m.Key() != "aws/scp-deny-baseline" {
		t.Fatalf("got %q", m.Key())
	}
}

func TestResolveModuleSuffix(t *testing.T) {
	m, err := ResolveModule(testModules(), "scp-deny-baseline")
	if err != nil {
		t.Fatal(err)
	}
	if m.Key() != "aws/scp-deny-baseline" {
		t.Fatalf("got %q", m.Key())
	}
}

func TestResolveModuleNotFound(t *testing.T) {
	_, err := ResolveModule(testModules(), "does-not-exist")
	var nf *NotFoundError
	if !errors.As(err, &nf) {
		t.Fatalf("expected NotFoundError, got %v", err)
	}
}

func TestResolveModuleAmbiguous(t *testing.T) {
	mods := append(testModules(), Module{Cloud: "oci", Name: "scp-deny-baseline", Dir: "/x/oci/scp-deny-baseline"})
	_, err := ResolveModule(mods, "scp-deny-baseline")
	var amb *AmbiguousError
	if !errors.As(err, &amb) {
		t.Fatalf("expected AmbiguousError, got %v", err)
	}
}

func TestResolveLeafSuffix(t *testing.T) {
	leafs := []Leaf{
		{Path: "envs/dev/aws/scp-baseline", Dir: "/x/envs/dev/aws/scp-baseline"},
		{Path: "envs/prod/aws/cloudtrail-org", Dir: "/x/envs/prod/aws/cloudtrail-org"},
		{Path: "accounts/aws/111122223333", Dir: "/x/accounts/aws/111122223333"},
	}

	l, err := ResolveLeaf(leafs, "aws/scp-baseline")
	if err != nil {
		t.Fatal(err)
	}
	if l.Path != "envs/dev/aws/scp-baseline" {
		t.Fatalf("got %q", l.Path)
	}

	// Exact full path must also work.
	l, err = ResolveLeaf(leafs, "accounts/aws/111122223333")
	if err != nil {
		t.Fatal(err)
	}
	if l.Path != "accounts/aws/111122223333" {
		t.Fatalf("got %q", l.Path)
	}
}

func TestResolveLeafNotFound(t *testing.T) {
	_, err := ResolveLeaf(nil, "nope")
	var nf *NotFoundError
	if !errors.As(err, &nf) {
		t.Fatalf("expected NotFoundError, got %v", err)
	}
}
