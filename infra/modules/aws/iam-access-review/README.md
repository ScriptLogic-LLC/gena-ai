# aws/iam-access-review

Stale access removal (backlog E4 / build.mdc §3.1): Access Analyzer for unused-access findings,
plus an inventory of IAM users for stale-access review (CC6.2 — "stale IAM users removed").

## Compliance
- SOC 2 — CC6.2; ISO 27001 — A.9; NIST 800-53 — AC-2, AC-6

## Inputs
- `org`, `env`
- optional: `analyzer_name`, `type`, `iam_user_names`, `mandatory_tags`
