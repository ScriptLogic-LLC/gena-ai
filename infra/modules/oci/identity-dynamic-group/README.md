# oci/identity-dynamic-group

Keyless identity split (build.mdc §3.3 / §5.1). OCI's no-static-keys primitive is the
dynamic group: a `matching_rule` scopes membership to an instance/principal/tag, never a
stored key. Read by default; the elevated write hat is opt-in.

- **Read** dynamic group + least-privilege read policy (standing triage/plan identity).
- **Write** dynamic group + scoped policy, created only when `enable_elevated_group = true`.

## Compliance
- SOC 2 — CC6.1, CC6.2; ISO 27001 — A.9; NIST 800-53 — AC-3, AC-6

## Gov note (§3.4)
Realm-agnostic: for OCI GovCloud, point the provider at the gov realm endpoint in the leaf
and scope `matching_rule` principals to the government tenancy.

## Inputs
- `org`, `env`, `tenancy_ocid`, `read_matching_rule`, `freeform_tags`
- optional: `read_statements_extra`, `write_matching_rule`, `write_policy_statements`,
  `enable_elevated_group` (default false)