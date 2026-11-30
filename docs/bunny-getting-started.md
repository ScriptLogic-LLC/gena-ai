# Bunny.net getting started

Bunny.net is an edge network (CDN) and storage provider. It has **no IAM policy engine**, so the
"control" here is edge configuration: a pull zone that fronts an origin, with token auth,
hotlink protection and (optionally) WAF, rate-limit and access-list rules layered on top.

The module is `infra/modules/bunny/pullzone-controls`, the leaf is
`infra/envs/dev/bunny/pullzone-controls`, and the provider is `BunnyWay/bunnynet` `~> 0.20`
(pinned; the registry has no `BunnyWay/terraform-provider-bunny`).

```mermaid
flowchart LR
    U["Visitor"] --> E["Bunny edge<br/>(pull zone)"]
    E --> C{"edge controls"}
    C -->|"token auth · referer rules"| O["Your origin<br/>TG_BUNNY_ORIGIN_URL"]
    C -->|"blocked"| X["403 at the edge"]
    W["WAF · rate limit · access list<br/>(attach as extra resources)"] -.-> C
```

## What the module creates today

`pullzone-controls` is deliberately a **scaffold**: it creates one pull zone, named
`<org>-<env>`, pointing at `origin_url`, on the `Standard` tier. That is all it enforces; it does
**not** itself turn on token auth or referer blocking. Those are shown below as the hardened
shape to add on top (and the attributes are valid for the pinned provider).

```hcl
module "pullzone_controls" {
  source     = "./modules/bunny/pullzone-controls"
  org        = "acme"
  env        = "dev"
  origin_url = "https://origin.example.com"
}
```

Variables: `org`, `env` (`dev`/`staging`/`prod`), `origin_url` (required, no default). Output:
`pullzone_id`.

## Setup

1. Create a Bunny.net account and generate an API key (account settings).
2. Export credentials and the origin. The provider reads `BUNNYNET_API_KEY`:

```bash
export BUNNYNET_API_KEY="..."                         # secret; never commit it
export TG_BUNNY_ORIGIN_URL="https://origin.example.com"
export TG_STATE_BUCKET="acme-tfstate"                 # the leaf's remote state (gcs backend)
```

3. Plan the leaf, review, then apply the saved plan:

```bash
cd infra/envs/dev/bunny/pullzone-controls
terragrunt plan -out=tfplan.binary
CONTROL_ALLOW_APPLY=1 terragrunt apply tfplan.binary    # only after review
```

The leaf's default `origin_url` is an **empty string** when `TG_BUNNY_ORIGIN_URL` is unset, so set
it before planning.

## Hardening: deny by default

Add these alongside the module's pull zone (or in your own root module). All attributes below are
valid for `BunnyWay/bunnynet` 0.20.3; the snippet was checked with `terraform validate`.

```hcl
resource "bunnynet_pullzone" "secure" {
  name = "secure-pullzone"

  origin {
    type = "OriginUrl"
    url  = "https://your-origin.com"
  }

  routing {
    tier = "Standard"
  }

  # Fail closed: token auth + hotlink/referer protection on.
  token_auth_enabled = true
  block_no_referer   = true
  block_root_path    = true
}

resource "bunnynet_storage_zone" "secure" {
  name      = "secure-storage"
  zone_tier = "Edge"
  region    = "DE"
}
```

For allowlists and abuse controls attach `bunnynet_pullzone_edgerule`, `bunnynet_pullzone_waf_rule`,
`bunnynet_pullzone_ratelimit_rule` and `bunnynet_pullzone_access_list` (all exist in the pinned
provider), and drive their values from `tfvars` so policy stays separate from data.

## Turning it on and off

```bash
gena modules status bunny/pullzone-controls
gena modules disable bunny/pullzone-controls   # skip it in the CI lint loop
gena leafs   disable bunny/pullzone-controls   # remove the leaf from terragrunt run-all
```

See [cli.md](cli.md) for what each mechanism does.

## Testing

```bash
cd infra/modules/bunny/pullzone-controls && terraform init -backend=false && terraform test
bash tests/module/bunny-pullzone-controls.sh        # structural gates + the above
```

`terraform test` uses `mock_provider "bunnynet"`, so it needs no API key. It asserts the zone name,
the origin URL and type, the routing tier, and that an invalid `env` is rejected. It cannot show
that Bunny accepts the configuration; only a real apply can.

## Checklist

- [ ] `BUNNYNET_API_KEY` exported (not committed)
- [ ] `TG_BUNNY_ORIGIN_URL` set to a real origin
- [ ] `terragrunt plan -out=tfplan.binary` reviewed
- [ ] token auth and referer blocking added if the zone serves protected content
- [ ] WAF, rate-limit or access-list rules attached where needed
- [ ] `bash tests/run_all.sh` green before opening a PR
