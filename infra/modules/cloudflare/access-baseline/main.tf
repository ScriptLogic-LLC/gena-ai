# Edge security defaults: strict TLS, min TLS 1.2, always HTTPS (build.mdc §3.10).
resource "cloudflare_zone_settings_override" "this" {
  zone_id = var.zone_id
  settings {
    ssl              = "strict"
    min_tls_version  = "1.2"
    always_use_https = "on"
  }
}

# Zone lockdown (deny-by-default URL/IP allowlist).
resource "cloudflare_zone_lockdown" "this" {
  zone_id = var.zone_id
  urls    = var.lockdown_urls

  dynamic "configurations" {
    for_each = var.allowed_ips
    content {
      target = "ip"
      value  = configurations.value
    }
  }
}

# Outputs moved to outputs.tf (module structure consistency, build.mdc §4).