# Off-hours resource scheduler (build.mdc §3.1 / FinOps: "Dev and staging
# switch off at night", schedule = "weekdays 07:00-20:00"). Scales named Auto Scaling
# groups to/from zero on cron recurrences so non-production workloads cost nothing
# overnight and on weekends.

resource "aws_autoscaling_schedule" "scale_down" {
  count                  = length(var.autoscaling_group_names)
  scheduled_action_name  = "${var.org}-${var.env}-scale-down-${count.index}"
  autoscaling_group_name = var.autoscaling_group_names[count.index]
  recurrence             = var.off_recurrence
  min_size               = var.scale_down_min
  max_size               = var.scale_down_max
  desired_capacity       = var.scale_down_desired

  lifecycle {
    precondition {
      condition     = alltrue([for k in var.required_tags : contains(keys(var.mandatory_tags), k)])
      error_message = "mandatory_tags must include every required_tags key (C3 cost-allocation contract)."
    }
    precondition {
      condition     = var.scale_down_min <= var.scale_down_desired && var.scale_down_desired <= var.scale_down_max
      error_message = "Off-hours window must satisfy scale_down_min <= scale_down_desired <= scale_down_max."
    }
  }
}

resource "aws_autoscaling_schedule" "scale_up" {
  count                  = length(var.autoscaling_group_names)
  scheduled_action_name  = "${var.org}-${var.env}-scale-up-${count.index}"
  autoscaling_group_name = var.autoscaling_group_names[count.index]
  recurrence             = var.on_recurrence
  min_size               = var.scale_up_min
  max_size               = var.scale_up_max
  desired_capacity       = var.scale_up_desired

  lifecycle {
    precondition {
      condition     = var.scale_up_min <= var.scale_up_desired && var.scale_up_desired <= var.scale_up_max
      error_message = "On-hours window must satisfy scale_up_min <= scale_up_desired <= scale_up_max."
    }
  }
}