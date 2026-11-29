# oci/monitor-alerts

OCI monitor alerts (backlog F1 / build.mdc §3.3): CPU alarm routed to an existing
notification destination.

## Compliance
- SOC 2 — CC7.2; ISO 27001 — A.12; NIST 800-53 — SI-4, CA-7

## Inputs
- `org`, `env`, `tenancy_ocid`, `metric_compartment_id`, `destination_ocid`
- optional: `namespace`, `query`, `resolution`, `pending_duration`, `severity`, `freeform_tags`
