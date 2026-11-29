# envs — leaf control configs

One `terragrunt.hcl` per (environment, cloud, control). Each leaf:

1. `include "root"` — pulls org conventions, mandatory tags, and the permission-kernel
   hooks from `infra/root.hcl` (the include is *not* root in name only — it is the shared
   policy anchor).
2. Declares a cloud-appropriate `remote_state` (S3 / GCS / Az Storage) and a generated
   `provider` block — **except** the OCI (`oci*`), Cloudflare, and Bunny leaves, which
   generate no backend by design and say why in a comment.
3. Points `terraform { source }` at the module (pin a tagged git ref like `?ref=vX.Y.Z` in
   production).
4. Passes only `inputs` (data), never HCL policy. Leaves additionally surface their env vars
   (`TG_*` documented in `env.example`); the GitHub leaf reads its repo list from
   `TG_GITHUB_REPOS`.

```
envs/<env>/<cloud>/<control>/terragrunt.hcl
```

Naming/sovereign qualifiers (build.mdc §8): `aws-gov`, `azure-gov`, `oci-gov` for
partition/realm variants; `github` under `dev/` is the SCM/CI surface (repo guardrails),
not a cloud.

Current inventory: 33 leaves + 1 account bootstrap = **34** configs (`envs/dev` ×27,
`envs/prod` ×6, `accounts` ×1). The `prod` split is deliberate: commercial `aws`
(org-trail audit) vs the `*-gov` sovereignty set.
