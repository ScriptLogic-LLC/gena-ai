# oci/cloud-guard-baseline

Detective guardrails (build.mdc §3.3): enable Cloud Guard (CSPM/CWPP) with a self-managed
configuration and a target over the tenancy root compartment. Detector/responder recipes
are attached via the module inputs.

## Compliance
- SOC 2 — CC6.1, CC7.2; ISO 27001 — A.12; NIST 800-53 — CA-7, SI-4

## Gov note (§3.4)
Set `reporting_region` to the gov region for OCI GovCloud (drive it from the leaf's
`local.cfg.region`).

## Inputs
- `org`, `env`, `tenancy_ocid`, `freeform_tags`
- optional: `reporting_region`, `self_manage_resources`, `detector_recipe_ids`,
  `responder_recipe_ids`