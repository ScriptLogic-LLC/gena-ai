# Contract variable: every control takes org for naming + drift traceability (§8),
# even though the Cloudflare provider authenticates via CLOUDFLARE_API_TOKEN
# with no org-scoped naming on zones. Intentionally unused.
# tflint-ignore: terraform_unused_declarations
variable "org" {
  type        = string
  description = "Organization short name. Informational: the Cloudflare provider authenticates via CLOUDFLARE_API_TOKEN (no org-scoped naming on zones)."
  # tflint-ignore: terraform_unused_declarations
}

# Contract variable: edge lockdown is environment-invariant by design (§8);
# kept for naming + drift traceability across controls. Intentionally unused.
# tflint-ignore: terraform_unused_declarations
variable "env" {
  type        = string
  description = "Environment name (dev|staging|prod). Informational: edge lockdown is environment-invariant by design."
  # tflint-ignore: terraform_unused_declarations
  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod."
  }
}

variable "zone_id" {
  type        = string
  description = "Cloudflare zone ID to secure."
}

variable "lockdown_urls" {
  type        = list(string)
  default     = ["*"]
  description = "URLs to lock down (deny-by-default)."
}

variable "allowed_ips" {
  type        = list(string)
  description = "IPs permitted to reach the locked-down URLs (least privilege)."
  validation {
    condition     = length(var.allowed_ips) > 0
    error_message = "allowed_ips must not be empty (deny-by-default lockdown)."
  }
}