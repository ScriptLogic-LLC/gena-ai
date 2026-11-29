# tflint config — the LINT judge (plan stage, both CIs). Runs GATING (no
# --minimum-failure-severity downgrade): errors block merge, warnings are
# reported but do not fail the build unless promoted per-rule below.
# Pinned: tflint v0.66.0 + rulesets below. Plugin installs need network
# (registry + GitHub releases) but NO cloud credentials — safe in Stage 1.
#
# Calibration: BASELINED 2026-11-26. The bundled `terraform` ruleset runs with
# preset = "recommended". Cloud rulesets (aws/google/azurerm) cover the three
# validated clouds; no ruleset exists for oci/cloudflare/github/alicloud/
# tencent/bunny — those modules are linted by the bundled terraform ruleset only.
# To accept a NEW finding you must add a per-resource `tflint-ignore` comment
# with a written reason in the same PR — an unlisted error blocks merge.
config {
  # Errors fail the build; warnings surface in the log for triage.
  format = "compact"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

plugin "aws" {
  enabled = true
  version = "0.50.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

plugin "google" {
  enabled = true
  version = "0.41.0"
  source  = "github.com/terraform-linters/tflint-ruleset-google"
}

plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}
