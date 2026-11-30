# Native terraform test fixtures for bunny/pullzone-controls (build.mdc §3.11).
# mock_provider, plan-only, no Bunny API key.
# Run: terraform init -backend=false && terraform test
mock_provider "bunnynet" {}

variables {
  org        = "acme"
  env        = "dev"
  origin_url = "https://origin.example.com"
}

run "pull_zone_uses_the_supplied_origin" {
  command = plan
  assert {
    condition     = bunnynet_pullzone.this.name == "acme-dev"
    error_message = "Pull zone name must be <org>-<env> (drift traceability)."
  }
  # origin/routing are single-nested blocks in this provider (not lists), so they
  # are addressed directly rather than through one().
  assert {
    condition     = bunnynet_pullzone.this.origin.type == "OriginUrl" && bunnynet_pullzone.this.origin.url == "https://origin.example.com"
    error_message = "Pull zone origin must be the supplied URL."
  }
  assert {
    condition     = bunnynet_pullzone.this.routing.tier == "Standard"
    error_message = "Routing tier must be Standard."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
