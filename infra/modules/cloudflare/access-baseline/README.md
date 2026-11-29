# cloudflare/access-baseline

Edge deny-by-default controls (build.mdc §3.10): strict TLS/HSTS via zone settings override, and IP-based zone lockdown (URL allowlist).

Zero Trust Access (`cloudflare_zero_trust_access_policy` + `cloudflare_access_application` with
`decision = "deny"`) is the identity-aware authorization engine — add it as a follow-on control;
this module covers the network-side deny-default.

## Compliance
- SOC 2 — CC6.1; ISO 27001 — A.9.1; NIST 800-53 — AC-3, SC-7

## Inputs
- `org`, `env`, `zone_id`, `lockdown_urls`, `allowed_ips`
