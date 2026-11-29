# alicloud/ram-baseline

RAM deny-baseline for Alibaba Cloud (build.mdc §3.8). Least privilege + deny dangerous
verbs; never attach `Aliyun*FullAccess`. The Resource Directory control policy
(`alicloud_resource_manager_control_policy`) is the SCP-equivalent and is a follow-on.

## Compliance
- SOC 2 — CC6.1; ISO 27001 — A.9; NIST 800-53 — AC-3

## Inputs
- `org`, `env`
