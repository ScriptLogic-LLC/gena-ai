terraform {
  required_version = ">= 1.6.0"
  required_providers {
    alicloud = {
      source = "aliyun/alicloud"
      # CONTRACT: reference-only — init resolves, but no version is pinned by
      # policy; pin an explicit version before promotion to prod (build.mdc §7.3).
    }
  }
}