# Native terraform test fixtures for cloudflare/access-baseline (build.mdc §3.10).
# Strict TLS + deny-by-default zone lockdown. mock_provider, plan-only, no credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "cloudflare" {}

variables {
  org         = "acme"
  env         = "dev"
  zone_id     = "0123456789abcdef0123456789abcdef"
  allowed_ips = ["10.0.0.0/8"]
}

run "edge_tls_is_strict_and_modern" {
  command = plan
  assert {
    condition     = one(cloudflare_zone_settings_override.this.settings).ssl == "strict"
    error_message = "SSL mode must be `strict` (full certificate validation to origin)."
  }
  assert {
    condition     = one(cloudflare_zone_settings_override.this.settings).min_tls_version == "1.2"
    error_message = "Minimum TLS version must be 1.2."
  }
  assert {
    condition     = one(cloudflare_zone_settings_override.this.settings).always_use_https == "on"
    error_message = "Always-use-HTTPS must be on."
  }
}

run "lockdown_covers_every_url_by_default" {
  command = plan
  assert {
    condition     = contains(cloudflare_zone_lockdown.this.urls, "*")
    error_message = "Default lockdown must cover every URL (deny-by-default)."
  }
}

run "lockdown_allows_only_the_listed_ips" {
  command = plan
  variables {
    allowed_ips = ["10.0.0.0/8", "192.0.2.10"]
  }
  assert {
    condition     = length(cloudflare_zone_lockdown.this.configurations) == 2
    error_message = "Exactly the supplied IPs/CIDRs must be allowed through the lockdown."
  }
  assert {
    condition     = alltrue([for c in cloudflare_zone_lockdown.this.configurations : c.target == "ip"])
    error_message = "Every lockdown allow entry must target an IP."
  }
}

run "empty_allowlist_rejected" {
  command = plan
  variables {
    allowed_ips = []
  }
  expect_failures = [var.allowed_ips]
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
