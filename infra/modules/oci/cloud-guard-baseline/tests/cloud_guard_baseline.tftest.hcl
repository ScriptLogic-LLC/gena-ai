# Native terraform test fixtures for oci/cloud-guard-baseline (build.mdc §3.3/§3.4).
# Detective baseline. mock_provider, plan-only, no cloud credentials.
# Run: terraform init -backend=false && terraform test
mock_provider "oci" {}

variables {
  org          = "acme"
  env          = "dev"
  tenancy_ocid = "ocid1.tenancy.oc1..example"
}

run "cloud_guard_enabled_and_targets_the_tenancy" {
  command = plan
  assert {
    condition     = oci_cloud_guard_cloud_guard_configuration.this.status == "ENABLED"
    error_message = "Cloud Guard must be ENABLED."
  }
  assert {
    condition     = oci_cloud_guard_target.this.target_resource_id == "ocid1.tenancy.oc1..example" && oci_cloud_guard_target.this.target_resource_type == "COMPARTMENT"
    error_message = "The target must cover the whole tenancy root compartment."
  }
  assert {
    condition     = oci_cloud_guard_target.this.display_name == "acme-dev-cloud-guard-target"
    error_message = "Target name must be <org>-<env>-cloud-guard-target."
  }
}

run "defaults_report_to_ashburn_and_self_manage" {
  command = plan
  assert {
    condition     = oci_cloud_guard_cloud_guard_configuration.this.reporting_region == "us-ashburn-1" && oci_cloud_guard_cloud_guard_configuration.this.self_manage_resources
    error_message = "Defaults: report to us-ashburn-1 and let Cloud Guard self-manage."
  }
}

run "gov_realm_reporting_region_is_overridable" {
  command = plan
  variables {
    reporting_region = "us-gov-ashburn-1"
  }
  assert {
    condition     = oci_cloud_guard_cloud_guard_configuration.this.reporting_region == "us-gov-ashburn-1"
    error_message = "OCI GovCloud must be able to report to a gov region (§3.4)."
  }
}

run "recipes_attach_only_when_supplied" {
  command = plan
  assert {
    condition     = length(oci_cloud_guard_target.this.target_detector_recipes) == 0 && length(oci_cloud_guard_target.this.target_responder_recipes) == 0
    error_message = "No recipes are attached unless their OCIDs are supplied."
  }
}

run "supplied_recipes_are_attached" {
  command = plan
  variables {
    detector_recipe_ids  = ["ocid1.cloudguarddetectorrecipe.oc1..a", "ocid1.cloudguarddetectorrecipe.oc1..b"]
    responder_recipe_ids = ["ocid1.cloudguardresponderrecipe.oc1..a"]
  }
  assert {
    condition     = length(oci_cloud_guard_target.this.target_detector_recipes) == 2 && length(oci_cloud_guard_target.this.target_responder_recipes) == 1
    error_message = "Each supplied recipe OCID must be attached to the target."
  }
}

run "invalid_env_rejected" {
  command = plan
  variables {
    env = "qa"
  }
  expect_failures = [var.env]
}
