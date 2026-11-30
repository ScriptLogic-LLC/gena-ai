# gena CLI

`gena` is the Controls-as-Code registry CLI. It discovers the Terraform policy library
(`infra/modules/<cloud>/<name>`) and the Terragrunt leaf configs (`infra/envs/**`,
`infra/accounts/**`), reports their state, and switches modules and leafs on or off.

It is dependency-free (Go standard library only), so it builds and tests with just the pinned
toolchain (`go 1.26.1`, see `go.mod`).

## Build

```bash
go build -o gena ./cmd/gena      # a binary in the current directory
go install ./cmd/gena            # or into $(go env GOPATH)/bin
go run ./cmd/gena modules list   # no build step
```

## Commands

```text
gena [--repo-root DIR] modules list
gena [--repo-root DIR] modules status  <cloud/name>
gena [--repo-root DIR] modules enable  <cloud/name>
gena [--repo-root DIR] modules disable <cloud/name>
gena [--repo-root DIR] leafs   list
gena [--repo-root DIR] leafs   status  <path>
gena [--repo-root DIR] leafs   enable  <path>
gena [--repo-root DIR] leafs   disable <path>
gena version | gena help
```

`--repo-root` defaults to the nearest ancestor of the working directory that contains
`infra/modules` (or a `.git` directory), so run `gena` from anywhere inside the checkout, or point
it at one: `gena --repo-root ~/work/gena-ai modules list`.

## How a command runs

```mermaid
flowchart TD
    A["gena modules|leafs verb [id]"] --> R["find repo root"]
    R --> D["discover modules or leafs<br/>(filesystem walk)"]
    D --> V{"verb"}
    V -->|"list · status"| RO["read-only: print, never write"]
    V -->|"enable · disable"| ID["resolve id → exactly one target"]
    ID -->|"0 matches"| NF["exit 1: not found"]
    ID -->|"2+ matches"| AM["exit 1: ambiguous, candidates listed"]
    ID -->|"1 match"| W{"target kind"}
    W -->|module| M["edit infra/.gena-state.json<br/>(disabled_modules list)"]
    W -->|leaf| L["rename terragrunt.hcl<br/>⇄ terragrunt.hcl.disabled"]
```

### Identifiers: any unique suffix works

A module is `<cloud>/<name>`; a leaf is its path under `infra/`. You may give any **unique suffix**:

```bash
gena modules status aws/scp-deny-baseline   # canonical
gena modules status scp-deny-baseline       # unique suffix
gena leafs   status envs/dev/aws/scp-baseline
gena leafs   status aws/scp-baseline
```

A suffix is matched as plain text, **not** by path segment, so short ones collide:

```console
$ gena modules status budget
error: module "budget" is ambiguous; matches: aws/finops-budget, azure/cost-budget, gcp/billing-budget, oci/budget
$ gena modules status oci/budget        # the full name is unique
```

`ine` matches a dozen modules because it ends `…-baseline` or `…-guardrails`. When in doubt, use
the `<cloud>/<name>` form.

## What enable and disable mean

| Target | Mechanism | Who honours it |
| --- | --- | --- |
| **Leaf** (`infra/envs/**`, `infra/accounts/**`) | renames `terragrunt.hcl` ⇄ `terragrunt.hcl.disabled` | `terragrunt run-all` stops seeing a disabled leaf |
| **Module** (`infra/modules/**`) | records the key in `infra/.gena-state.json` | the tflint loop in both CIs skips it |

```bash
gena leafs disable aws/scp-baseline     # pull one leaf out of run-all, then…
gena leafs enable  aws/scp-baseline     # …put it back
gena modules disable bunny/pullzone-controls
git diff infra/.gena-state.json         # the registry is plain JSON, reviewable
```

```json
{ "version": 1, "disabled_modules": ["bunny/pullzone-controls"] }
```

- `list` and `status` **never write**. `enable`/`disable` write only when something changes, and
  print `already enabled` or `already disabled` otherwise.
- Disabling a module does **not** exclude it from `tests/run_all.sh`. The suite still sweeps every
  module on purpose, so a disabled module cannot rot unnoticed.
- The registry file is created on the first `disable` (a fresh checkout has none) and is meant to
  be committed.

## Reading the output

```console
$ gena modules list
MODULE                      STATE     STATUS
aws/finops-budget           enabled   validated
...
$ gena modules status aws/identity-oidc
aws/identity-oidc
  path      /…/infra/modules/aws/identity-oidc
  state     enabled
  status    validated
  files     main.tf=yes variables.tf=yes versions.tf=yes README.md=yes outputs.tf=yes lockfile=yes
  pinned    yes
  reference no
$ gena leafs list          # last line, e.g.:  41 leafs (41 enabled, 0 disabled)
```

| STATUS | Meaning |
| --- | --- |
| `validated` | provider pinned **and** `.terraform.lock.hcl` committed |
| `reference` | `versions.tf` carries `CONTRACT: reference-only` (unpinned by design) |
| `pending` | neither: not promotable yet |

This is the same classification `tests/lib/run_module.sh` uses. The totals come from the
filesystem, and `bash tests/docs_counts.sh` prints the same module and leaf counts.

## Exit codes

| Code | When |
| --- | --- |
| `0` | success; also `help` and `version` |
| `1` | runtime error: id not found, id ambiguous, **missing id operand**, bad repo root, I/O failure |
| `2` | usage error: unknown command, subcommand or flag; `--repo-root` with no value; too many arguments |

`gena modules status` with no id exits **1**, not 2; a Go test pins that, so scripts can rely on it.

## Typical workflows

```bash
# 1. Is every module healthy?
gena modules list | grep -v validated

# 2. Take a control out of the CI lint loop, with a reviewable diff
gena modules disable aws/s3-object-lock
git add infra/.gena-state.json && git commit -m "pause s3-object-lock lint"

# 3. Find a module's leaf, then plan only that
gena leafs list | grep finops
cd infra/envs/dev/aws/finops-budget && terragrunt plan -out=tfplan.binary
```

## Tests

```bash
go test ./...
```

Covers discovery (modules and leafs), repo-root resolution, registry round-trips including corrupt
input, id resolution (exact, suffix, ambiguous), `list`/`status` output, enable/disable round-trips
for both mechanisms, exit codes, and a guard test against the real `infra/modules` tree. CI runs
it on every change and it gates.
