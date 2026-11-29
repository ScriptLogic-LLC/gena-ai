# Bunny.net edge controls (build.mdc §3.11). Bunny.net has no IAM policy engine —
# controls are edge/access configuration (token auth, hotlink/referer allow-denies,
# rate limits). This scaffold creates the pull zone with a URL origin; add edge-rule
# blocks on top for your allowlists.
resource "bunnynet_pullzone" "this" {
  name = "${var.org}-${var.env}"

  origin {
    type = "OriginUrl"
    url  = var.origin_url
  }

  routing {
    tier = "Standard"
  }
}

output "pullzone_id" {
  description = "Pull zone ID (evidence artifact)."
  value       = bunnynet_pullzone.this.id
}