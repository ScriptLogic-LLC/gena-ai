// Command gena is the Controls-as-Code CLI: a registry over the Terraform
// policy library (infra/modules) and the Terragrunt leaf configs
// (infra/envs**, infra/accounts**). See `gena help` for usage.
package main

import (
	"os"

	"github.com/dbath/gena-cli/internal/gena"
)

func main() {
	os.Exit(gena.NewCLI(os.Stdout, os.Stderr).Run(os.Args[1:]))
}
