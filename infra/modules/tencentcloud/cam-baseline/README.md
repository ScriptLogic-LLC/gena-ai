# tencentcloud/cam-baseline

Reference implementation (build.mdc §3.9). CAM policy deny-baseline for Tencent Cloud.
**Verify schema against `tencentcloudstack/tencentcloud` docs before `apply`**; CloudAudit
(`tencentcloud_audit`) and Organization SCP-style controls are follow-ons.

## Compliance
- SOC 2 — CC6.1; ISO 27001 — A.9; NIST 800-53 — AC-3

## Inputs
- `org`, `env`
