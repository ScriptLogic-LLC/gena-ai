# Keyless identity split (build.mdc §3.3 / §5.1). OCI's no-static-keys primitive is
# the dynamic group: a matching rule scopes membership to an instance/principal/tag,
# never a stored key. READ is standing; WRITE is opt-in (enable_elevated_group).

locals {
  read_group_name  = "${var.org}-${var.env}-triagero"
  write_group_name = "${var.org}-${var.env}-apply"
}

resource "oci_identity_dynamic_group" "read" {
  compartment_id = var.tenancy_ocid
  name           = local.read_group_name
  description    = "Standing read-only identity (triage + plan), build.mdc §5.1"
  matching_rule  = var.read_matching_rule
  freeform_tags  = var.freeform_tags
}

resource "oci_identity_dynamic_group" "write" {
  count          = var.enable_elevated_group ? 1 : 0
  compartment_id = var.tenancy_ocid
  name           = local.write_group_name
  description    = "JIT elevated write identity (apply), build.mdc §5.1"
  matching_rule  = var.write_matching_rule
  freeform_tags  = var.freeform_tags
}

resource "oci_identity_policy" "read" {
  compartment_id = var.tenancy_ocid
  name           = "${var.org}-${var.env}-read-policy"
  description    = "Least-privilege read policy (build.mdc §5.1)"
  statements = concat([
    "allow dynamic-group ${local.read_group_name} to read all-resources in tenancy",
  ], var.read_statements_extra)
  freeform_tags = var.freeform_tags
}

resource "oci_identity_policy" "write" {
  count          = var.enable_elevated_group ? 1 : 0
  compartment_id = var.tenancy_ocid
  name           = "${var.org}-${var.env}-write-policy"
  description    = "Scoped JIT write policy (build.mdc §5.1)"
  statements     = var.write_policy_statements
  freeform_tags  = var.freeform_tags

  lifecycle {
    precondition {
      # Belt-and-suspenders behind the variable validation: the write hat must
      # never be able to run a broad tenancy-wide manage statement (§2.2 / §5.1).
      condition     = alltrue([for s in var.write_policy_statements : !strcontains(s, "manage all-resources in tenancy")])
      error_message = "Refusing broad 'manage all-resources in tenancy' on the write policy (§2.2 / §5.1)."
    }
  }
}