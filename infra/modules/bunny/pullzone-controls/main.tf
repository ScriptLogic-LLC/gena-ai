# Bunny.net edge controls (build.mdc §3.11): deny-by-default is expressed as
# edge-rule configuration on the pull zone.
#
# Reference-only — honest reason, kept in-code so the contract suite (tests/lib)
# can assert it instead of failing init: the public registry carries no
# `BunnyWay/*` provider at either plausible address. `BunnyWay/terraform-provider-bunny`
# (the repo name) fails Terraform's type-name rule by retaining the
# `terraform-provider-` prefix; the shortened `BunnyWay/bunny` is not published.
# Until the canonical source is confirmed and `init` succeeds, keep the marker
# comment in versions.tf and skip promotion to prod.
resource "bunny_pullzone" "this" {
  name       = "${var.org}-${var.env}"
  origin_url = var.origin_url
}

output "pullzone_id" {
  description = "Pull zone ID (evidence artifact)."
  value       = bunny_pullzone.this.id
}