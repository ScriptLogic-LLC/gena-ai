# Detective guardrails (build.mdc §3.3). Cloud Guard is OCI's native CSPM/CWPP
# engine: a self-managed configuration plus a target over the tenancy root
# compartment. Detector/responder recipes are attached via the module inputs.

resource "oci_cloud_guard_cloud_guard_configuration" "this" {
  compartment_id        = var.tenancy_ocid
  reporting_region      = var.reporting_region
  status                = "ENABLED"
  self_manage_resources = var.self_manage_resources
}

resource "oci_cloud_guard_target" "this" {
  compartment_id       = var.tenancy_ocid
  display_name         = "${var.org}-${var.env}-cloud-guard-target"
  target_resource_id   = var.tenancy_ocid
  target_resource_type = "COMPARTMENT"
  freeform_tags        = var.freeform_tags

  dynamic "target_detector_recipes" {
    for_each = var.detector_recipe_ids
    content {
      detector_recipe_id = target_detector_recipes.value
    }
  }

  dynamic "target_responder_recipes" {
    for_each = var.responder_recipe_ids
    content {
      responder_recipe_id = target_responder_recipes.value
    }
  }
}