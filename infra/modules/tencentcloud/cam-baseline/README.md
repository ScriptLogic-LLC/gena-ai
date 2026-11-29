# tencentcloud/cam-baseline

CAM deny-baseline for Tencent Cloud (build.mdc §3.9). Least privilege + deny dangerous
verbs; never attach `Qcloud*FullAccess`. CloudAudit (`tencentcloud_audit`) and
Organization SCP-style controls are follow-ons.

## Compliance
- SOC 2 — CC6.1; ISO 27001 — A.9; NIST 800-53 — AC-3

## Inputs
- `org`, `env`
