# Native terraform test fixtures for aws/resource-scheduler (C2/C3, FinOps).
# mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "aws" {}

variables {
  org                     = "acme"
  env                     = "dev"
  autoscaling_group_names = ["asg-1", "asg-2"]
  mandatory_tags = {
    owner                 = "platform-engineering"
    "cost-center"         = "0123"
    "data-classification" = "internal"
    compliance            = "soc2"
  }
}

run "schedules_scale_down_and_up_per_asg" {
  command = plan
  assert {
    condition     = length(aws_autoscaling_schedule.scale_down) == 2 && length(aws_autoscaling_schedule.scale_up) == 2
    error_message = "One scale-down and one scale-up schedule per ASG."
  }
  assert {
    condition     = aws_autoscaling_schedule.scale_down[0].recurrence == "0 20 * * 1-5" && aws_autoscaling_schedule.scale_up[0].recurrence == "0 7 * * 1-5"
    error_message = "Default windows are weekdays 07:00-20:00 UTC (FinOps off-hours)."
  }
  assert {
    condition     = aws_autoscaling_schedule.scale_down[0].desired_capacity == 0
    error_message = "Off-hours default must scale to zero."
  }
}

run "no_asgs_is_a_noop" {
  command = plan
  variables {
    autoscaling_group_names = []
  }
  assert {
    condition     = length(aws_autoscaling_schedule.scale_down) == 0 && length(aws_autoscaling_schedule.scale_up) == 0
    error_message = "Empty autoscaling_group_names must create nothing."
  }
}

run "missing_cost_tags_rejected" {
  command = plan
  variables {
    mandatory_tags = {}
  }
  expect_failures = [aws_autoscaling_schedule.scale_down]
}

run "partial_cost_tags_rejected" {
  command = plan
  variables {
    mandatory_tags = { owner = "platform-engineering" }
  }
  expect_failures = [aws_autoscaling_schedule.scale_down]
}

run "invalid_required_tag_rejected" {
  command = plan
  variables {
    required_tags = ["owner", "widget"]
  }
  expect_failures = [var.required_tags]
}

run "scale_down_min_above_max_rejected" {
  command = plan
  variables {
    scale_down_min     = 5
    scale_down_max     = 3
    scale_down_desired = 4
  }
  expect_failures = [aws_autoscaling_schedule.scale_down]
}

run "scale_up_desired_outside_window_rejected" {
  command = plan
  variables {
    scale_up_min     = 1
    scale_up_max     = 2
    scale_up_desired = 9
  }
  expect_failures = [aws_autoscaling_schedule.scale_up]
}
