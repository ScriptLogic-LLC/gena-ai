# bunny/pullzone-controls

Reference implementation (build.mdc §3.11). Bunny.net has no IAM policy engine — controls are
edge-rule configuration (allow/deny, hotlink protection, token auth). This stub creates the pull
zone; **verify the provider schema (`BunnyWay/terraform-provider-bunny`) before `apply`** and add
edge-rule blocks for your allowlists (drive them from `tfvars` to keep policy decoupled).

## Compliance
- SOC 2 — CC6.1 (edge access); ISO 27001 — A.9.1

## Inputs
- `org`, `env`, `origin_url`
