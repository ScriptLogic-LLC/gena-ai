# alicloud/ram-baseline

Reference implementation (build.mdc §3.8). RAM policy deny-baseline for Alibaba Cloud. This
module is a starting point — **verify resource schema against the `aliyun/alicloud`
provider docs before `apply`**; the Resource Directory control policy
(`alicloud_resource_manager_control_policy`) is the SCP-equivalent and should be added as
a follow-on.

## Compliance
- SOC 2 — CC6.1; ISO 27001 — A.9; NIST 800-53 — AC-3

## Inputs
- `org`, `env`
