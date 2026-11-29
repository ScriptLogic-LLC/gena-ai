# oci/budget

FinOps guardrails (build.mdc §3.3): a monthly budget over the governed tenancy with
forecast + actual alert rules. Findings close only when the saving shows on the next bill.

## Compliance
- SOC 2 — CC1.2 (budget governance); ISO 27001 — A.5; NIST 800-53 — CP-10

## Gov note (§3.4)
Realm-agnostic; pass the gov tenancy OCID and set `TG_OCI_GOV_*` in the leaf.

## Inputs
- `org`, `env`, `tenancy_ocid`, `freeform_tags`
- optional: `monthly_limit`, `alert_threshold_percent`, `alert_email_addresses`,
  `alert_message`, `required_tags` (C3 allow-list), `allow_unattributed` (C4 guard — set true only for deliberate unattributed exceptions; budget IDs emit null)