# Cloudflare access-baseline outputs (build.mdc §8).

output "zone_settings_id" {
  description = "Zone settings override ID (evidence artifact)."
  value       = cloudflare_zone_settings_override.this.id
}

output "zone_lockdown_id" {
  description = "Zone lockdown ID (evidence artifact)."
  value       = cloudflare_zone_lockdown.this.id
}