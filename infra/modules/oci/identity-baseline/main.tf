# Tenancy is the policy boundary (build.mdc §3.3).
resource "oci_identity_compartment" "this" {
  compartment_id = var.tenancy_ocid
  description    = "Governance boundary compartment (build.mdc §3.3)"
  name           = "${var.org}-${var.env}-controls"
  freeform_tags  = var.freeform_tags
}

# Deny dangerous operations via the OCI policy language (allow/deny + where).
resource "oci_identity_policy" "deny_baseline" {
  compartment_id = var.tenancy_ocid
  description    = "Deny dangerous operations (build.mdc §3.3)"
  name           = "${var.org}-${var.env}-identity-deny"
  statements = [
    "deny any-user to manage keys in tenancy where request.operation='DeleteKey'",
    "deny any-user to manage keys in tenancy where request.operation='ScheduleKeyDeletion'",
    "deny any-user to manage instances in tenancy where request.operation='Terminate'",
    "deny any-user to manage buckets in tenancy where request.operation='DeleteBucket'",
  ]
  freeform_tags = var.freeform_tags
}

# Guardrail tag namespace for mandatory tagging (§3.3 / §8).
resource "oci_identity_tag_namespace" "this" {
  compartment_id = var.tenancy_ocid
  description    = "Guardrail tag namespace (build.mdc §3.3)"
  name           = "${var.org}-tags"
  freeform_tags  = var.freeform_tags
}

# Outputs moved to outputs.tf (module structure consistency, build.mdc §4).