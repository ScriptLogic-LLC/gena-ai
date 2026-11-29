# accounts — boundary scaffolding

One `terragrunt.hcl` per governed boundary (AWS account, GCP project/folder, Azure
subscription, OCI compartment/tenancy). These bootstrap the **identity + remote-state +
provider** plumbing that the `envs/` leaves then consume (build.mdc §4: separate `envs`
from `accounts`).

```
accounts/<cloud>/<account-id>/terragrunt.hcl
```

Current: `accounts/aws/111122223333` (identity bootstrap). It opts into
`enable_elevated_role = true` on `modules/aws/identity-oidc` — because an account boundary
is itself a production governance target — and leaves `permissions_boundary_arn` commented
until the `aws/permissions-boundary` module is attached (§8 conventions).

Add OIDC/WIF/federated-identity bootstrap here first (read identity + JIT write identity), then wire environment leaves to the resulting role/SA/identity.
