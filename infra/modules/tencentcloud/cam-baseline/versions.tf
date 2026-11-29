terraform {
  required_version = ">= 1.6.0"
  required_providers {
    tencentcloud = {
      source = "tencentcloudstack/tencentcloud"
      # CONTRACT: reference-only — init resolves, but no version is pinned by
      # policy; pin an explicit version before promotion (§7.3).
    }
  }
}