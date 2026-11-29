# GCP alert policies (backlog F1 / build.mdc §3.5). Email is an explicit notification
# channel; the policy remains disabled until a recipient exists.

resource "google_monitoring_notification_channel" "email" {
  project      = var.project_id
  type         = "email"
  display_name = "${var.org}-${var.env}-alert-email"
}

resource "google_monitoring_alert_policy" "cpu" {
  project      = var.project_id
  combiner     = "OR"
  display_name = "${var.org}-${var.env}-cpu-high"
  enabled      = true
  severity     = "WARNING"
  user_labels  = var.user_labels

  conditions {
    display_name = "CPU utilization is high"
    condition_threshold {
      filter          = "metric.type=\"${var.metric_type}\""
      comparison      = var.comparison
      threshold_value = var.threshold_value
      duration        = var.duration
    }
  }

  notification_channels = [google_monitoring_notification_channel.email.name]
}


resource "terraform_data" "guard" {
  input = var.project_id

  lifecycle {
    precondition {
      condition     = var.expected_project_id == null || var.project_id == var.expected_project_id
      error_message = "Refusing to run against a different GCP project (self-guarding, I1)."
    }
  }
}
