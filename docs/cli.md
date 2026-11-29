# gena CLI

`gena` is the Controls-as-Code registry CLI. It discovers the Terraform policy
library (`infra/modules/<cloud>/<name>`) and the Terragrunt leaf configs
(`infra/envs/**`, `infra/accounts/**`), reports their state, and toggles modules
and leafs on/off.

The CLI is dependency-free (Go standard library only), so it builds and tests
hermetically with the pinned Go toolchain (see `go.mod`, `go 1.26.1`).

## Build / install

```bash
# build a binary
go build -o gena ./cmd/gena

# or install to $(go env GOPATH)/bin
go install ./cmd/gena
```

## Usage

```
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
```

### `--repo-root`

Defaults to the nearest ancestor of the working directory that contains
`infra/modules` (or a `.git` directory). Override it to point at a checkout from
anywhere:

```bash
gena --repo-root ~/work/gena-ai modules list
```

### Identifiers

Modules take the canonical `<cloud>/<name>` form, leaves take the
`infra/`-relative path — but any **unique suffix** is accepted:

```bash
gena modules enable aws/scp-deny-baseline   # canonical
gena modules enable scp-deny-baseline       # unique suffix

gena leafs enable envs/dev/aws/scp-baseline # canonical path
gena leafs enable aws/scp-baseline          # unique suffix
```

An identifier that matches nothing fails with exit code 1; one that matches more
than one target fails with exit code 1 and lists the candidates.

## What "enable/disable" means

The two kinds of inventory use two different, but each genuinely functional,
mechanisms:

- **Leafs** (`infra/envs/**`, `infra/accounts/**`) are Terragrunt configs, so
  toggling renames the config file — the mechanism Terragrunt's own `run-all`
  discovery honors:

  - `enable`  → `terragrunt.hcl.disabled` → `terragrunt.hcl`
  - `disable` → `terragrunt.hcl` → `terragrunt.hcl.disabled`

- **Modules** are reusable library code with no runtime discovery, so toggling
  records the module in a git-friendly registry, `infra/.gena-state.json`:

  ```json
  {
    "version": 1,
    "disabled_modules": ["aws/scp-deny-baseline"]
  }
  ```

  The registry is committed (reviewable) and is the source of truth for CI and
  other tooling that walks the module library. `list`/`status` read it back.

Read commands (`list`, `status`) never write to disk.

## Module status

`modules list` classifies each module the same way the bash contract suite
(`tests/lib/run_module.sh`) does:

| Status | Meaning |
| --- | --- |
| `validated` | version-pinned provider + committed `.terraform.lock.hcl` (promoted) |
| `reference` | `versions.tf` asserts `CONTRACT: reference-only` (unpinned by design) |
| `pending` | exists but no lockfile and no reference-only contract |

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | success |
| 1 | runtime error (not found, ambiguous, bad repo root, I/O failure) |
| 2 | usage error (unknown command/flag/subcommand, too many args) |

## Examples

```bash
# What's in the library, and its state?
gena modules list

# One module in detail
gena modules status bunny/pullzone-controls

# Exclude the Bunny reference module from CI-driven walks
gena modules disable bunny/pullzone-controls
gena modules enable bunny/pullzone-controls

# All Terragrunt leaves and their state
gena leafs list

# Pull a leaf out of terragrunt run-all, then put it back
gena leafs disable aws/scp-baseline
gena leafs enable aws/scp-baseline
```

## Tests

```bash
go test ./...
```

The suite covers discovery (modules + leafs), repo-root resolution, registry
round-trips (including corrupt input), name resolution (exact/suffix/ambiguous),
`list`/`status` output, and enable/disable round-trips for both mechanisms, plus
a guard test against the real `infra/modules` tree.