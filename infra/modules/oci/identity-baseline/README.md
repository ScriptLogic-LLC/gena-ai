# oci/identity-baseline

Compartment + identity-policy deny + guardrail tag namespace (build.mdc §3.3). OCI's policy is
attach/allow style, so deny-by-default is enforced via explicit `deny … where
request.operation='…'` statements over the tenancy.

## Compliance
- SOC 2 — CC6.1; ISO 27001 — A.9; NIST 800-53 — AC-3, CM-5

## Gov note (§3.4)
For OCI GovCloud, point the `oci` provider at the government realm endpoint in the leaf's generated provider block; this module is realm-agnostic.

## Inputs
- `org`, `env`, `tenancy_ocid`, `freeform_tags`
