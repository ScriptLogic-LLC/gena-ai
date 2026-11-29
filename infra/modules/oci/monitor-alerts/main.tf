# OCI monitor alerts (backlog F1 / build.mdc §3.3). Uses an existing notification
# destination because the topic is externally managed scope data.

resource "oci_monitoring_alarm" "cpu" {
  compartment_id        = var.tenancy_ocid
  metric_compartment_id = var.metric_compartment_id
  display_name          = "${var.org}-${var.env}-cpu-high"
  namespace             = var.namespace
  query                 = var.query
  resolution            = var.resolution
  pending_duration      = var.pending_duration
  severity              = var.severity
  destinations          = [var.destination_ocid]
  is_enabled            = true
  freeform_tags         = var.freeform_tags
}
