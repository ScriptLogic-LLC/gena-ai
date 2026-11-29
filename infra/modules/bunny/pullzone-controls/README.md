# bunny/pullzone-controls

Pull-zone controls for Bunny.net (build.mdc §3.11). Bunny.net has no IAM policy engine —
controls are edge/access configuration (token auth, hotlink/referer allow-denies, rate
limits). This scaffold creates the pull zone with a URL origin; add edge-rule blocks on top.

## Compliance
- SOC 2 — CC6.1 (edge access); ISO 27001 — A.9.1

## Inputs
- `org`, `env`, `origin_url`
