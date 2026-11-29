# aws/permissions-boundary

IAM permissions-boundary **ceilings** for control identities (build.mdc §3.1 / AWS
integration contract). A permissions boundary is an allowlist applied as the hard upper
bound on a role: even a role carrying `AdministratorAccess` cannot perform an action
outside it.

Two ceilings, not one — the module encodes the two-hat split structurally, so read-only
stays read-only *by construction*, not by reviewer diligence:

- `boundary read` — what the triagero (plan) hat may EVER do. Describe/list/get only,
  plus `iam:SimulatePrincipalPolicy` for the agent's self-check.
- `boundary elevated` — the read ceiling PLUS the bounded write verbs the approved
  controls need.

The control contract requires the boundary to permit `iam:SimulatePrincipalPolicy` so the
agent can verify its own effective permissions — enforced here with `precondition`s on
both policies, plus guards that refuse writes in the read ceiling and `*`/`iam:*` in the
elevated one.

Wire `read_role <- read_boundary_arn` and `write_role <- elevated_boundary_arn` through
the `identity-oidc` module's `permissions_boundary_arn` input (two attachments, matched
per hat).

## Compliance
- SOC 2 — CC6.1/CC6.3 (least privilege); ISO 27001 — A.9.2.3
- NIST 800-53 — AC-3, AC-6 (least privilege)

## Inputs
- `org`, `env`, `boundary_read_actions` (validated: no write verbs, no `*`), `boundary_write_actions` (validated: no `*`/`iam:*`), `mandatory_tags`

## Outputs
- `read_boundary_arn` / `elevated_boundary_arn` (+ names and ids) — evidence artifacts proving which ceiling each hat carries.
