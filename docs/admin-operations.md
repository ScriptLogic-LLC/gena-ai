# Admin operations guide (build.mdc §8 / §7.1)

Operational reference for the people running the Controls-as-Code engine: which switches exist,
what they do, and how to turn a control or a judge off safely.

## 1. CI judge toggles

Each plan-stage judge is switched by a repo/CI variable. Gating judges default **on**; advisory
judges default **off**. Full behaviour of each judge is in [judges.md](judges.md).

| Variable | Default | Posture | Effect |
| --- | --- | --- | --- |
| `TG_JUDGE_TFLINT` | `true` | **GATING** | lint every module |
| `TG_JUDGE_CHECKOV` | `true` | **GATING** | security scan of `infra/modules` |
| `TG_JUDGE_CONFTEST` | `true` | **GATING** | Rego policy unit tests + `deny` rules on plan JSON |
| `TG_JUDGE_TRIVY` | `false` | advisory | IaC + container scan |
| `TG_JUDGE_SEMGREP` | `false` | advisory | SAST (registry HCL rules) |
| `TG_JUDGE_TRUFFLEHOG` | `false` | advisory | secret scan |
| `TG_JUDGE_TERRATEST` | `false` | advisory | real-AWS integration tests (needs a dev account) |

Set a **gating** variable to `false` to turn that judge off. Set an **advisory** variable to
`true` to turn it on. Anything else leaves the default.

```mermaid
flowchart TD
    Q{"Which kind of judge?"} -->|gating| G{"variable == 'false' ?"}
    Q -->|advisory| A{"variable == 'true' ?"}
    G -->|yes| OFF["skipped — SKIPPED line in the log"]
    G -->|no or unset| ON["runs and can fail the build"]
    A -->|yes| RUN["runs, never blocks"]
    A -->|no or unset| SKIP["skipped"]
```

Where to set them:

| Provider | Location | Syntax |
| --- | --- | --- |
| GitHub | Settings → Secrets and variables → Actions → **Variables** | name + value |
| GitLab | Settings → CI/CD → **Variables** | name + value |
| Reference | `infra/env.example` (commented) | documentation only; not exported to the shell |

### One-off override from the *Run workflow* form (GitHub)

Actions → **controls-plan-apply** → *Run workflow* shows one field per judge (all seven). Each
judge resolves **manual input > repo variable > built-in default**, once, at the top of the job:

```yaml
env:
  JUDGE_SEMGREP: ${{ inputs.TG_JUDGE_SEMGREP || vars.TG_JUDGE_SEMGREP || 'false' }}
```

| Run form field | Repo variable | Result for a **gating** judge (default `true`) | Result for an **advisory** judge (default `false`) |
| --- | --- | --- | --- |
| *(blank)* | *(unset)* | runs | skipped |
| *(blank)* | `false` | skipped | skipped |
| *(blank)* | `true` | runs | runs |
| `false` | `true` | skipped for this run | skipped for this run |
| `true` | `false` | runs for this run | runs for this run |

Leave a field **blank** to fall through to the repo variable; a typed value wins for that one run
only and changes nothing in the repository. The fields have deliberately **no default**: a default
would always win and silently mask the repo variable. Pull-request runs have no manual inputs, so
they always use the repo variable (or the built-in default).

Behaviour is pinned by `python3 tests/ci/judge_resolution_test.py` (all 7 judges against the real
workflow) and `bash tests/ci/judge_resolution_negative.sh` (proves that checker rejects four
realistic mistakes). Both model GitHub's documented rules for `||` and for a missing `inputs`
property (empty string, which is falsy); they do **not** replace one real run on GitHub, which has
not happened yet. GitLab has no equivalent form: set the CI/CD variable, or pass it when starting
a pipeline manually.

`TG_CI_PROVIDER` selects the whole CI side (`auto`/`github` → GitHub Actions, `gitlab` →
GitLab CI, anything else disables both and fails closed). See the root [README](README.md) §3.

## 2. Turning a control off

Use the `gena` CLI ([cli.md](cli.md)); it records the change in a reviewable file instead of
deleting code.

```bash
gena modules list                              # what exists, and its status
gena modules disable bunny/pullzone-controls   # CI skips it (infra/.gena-state.json)
gena leafs disable aws/scp-baseline            # terragrunt run-all stops seeing it
gena leafs enable  aws/scp-baseline            # put it back
```

| Target | Mechanism | Who honours it |
| --- | --- | --- |
| Module | listed in `infra/.gena-state.json` | the tflint loop in both CIs |
| Leaf | `terragrunt.hcl` ↔ `terragrunt.hcl.disabled` | `terragrunt run-all` |

Disabling a module does **not** skip its tests: `tests/run_all.sh` still sweeps every
`tests/module/*.sh`. That is deliberate, so a disabled module cannot rot unnoticed.

## 3. Routine checks

```bash
bash tests/run_all.sh              # structural gates + terraform test, whole library
bash tests/run_tftests.sh <c>/<m>  # one module's behavioural tests
bash tests/docs_counts.sh --check  # docs must match the filesystem inventory
conftest verify --policy infra/.conftest/policies
```

## 4. Day-2 problems

| Symptom | Cause | Fix |
| --- | --- | --- |
| `no space left on device` during `terraform init` | every module downloads ~650 MB of providers | `export TF_PLUGIN_CACHE_DIR=$HOME/.terraform.d/plugin-cache`; delete stale `infra/modules/*/*/.terraform` (gitignored, regenerated by `init`) |
| a gating judge shows green but a step failed | `cmd \| tee` without `pipefail` | GitHub: `defaults.run.shell: bash`; GitLab: `set -o pipefail` (both already set) |
| `docs_counts.sh --check` fails | a doc states an old module/leaf count | update the number from `bash tests/docs_counts.sh` |
| Conftest cannot parse the policy | pre-v1 Rego | use `import rego.v1`, `deny contains msg if { … }` |
| apply refused | no saved plan, or `CONTROL_ALLOW_APPLY` unset | by design: plan first, approve, then apply only `tfplan.binary` |

## 5. Not provisioned yet

- **Infracost** is a documented skip; it needs a credentialed **read-only** estimate environment
  that does not exist. It is not faked and not wired to fail.
- **Terratest** is off until a dev AWS account with the permissions in [terratest.md](terratest.md)
  is provisioned.
- No live `apply`/`plan` against a real cloud has been exercised in this repository; behaviour is
  proven with mocked `terraform test` runs, so first use in a real account should be a `plan`.
