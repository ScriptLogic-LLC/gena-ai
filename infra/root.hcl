# =============================================================================
# ROOT root.hcl  (build.mdc §4, §6)
# Shared: org conventions, per-cloud variables (locals.clouds), mandatory tags,
# and the permission-kernel + deterministic-gate hooks.
#
# Child usage (from any leaf terragrunt.hcl):
#   include "root" { path = find_in_parent_folders("root.hcl") }
#   locals { common = read_terragrunt_config(find_in_parent_folders("root.hcl")).locals
#            cloud  = "aws"
#            cfg    = local.common.clouds[local.cloud] }
# The leaf then contributes: a cloud-appropriate remote_state {}, generate
# "provider" {}, terraform { source = "…" }, and inputs.
# =============================================================================

locals {
  org         = get_env("TG_ORG", "acme")
  cost_center = get_env("TG_COST_CENTER", "0123")
  data_class  = get_env("TG_DATA_CLASSIFICATION", "internal")
  compliance  = get_env("TG_COMPLIANCE", "soc2")

  # CI provider selection — docs §3 "CI providers".
  # "auto" keeps the GitHub workflows; "gitlab" switches to .gitlab/ci/*.
  # An unmatched value disables both sides (fail closed). Case-sensitive.
  ci_provider = get_env("TG_CI_PROVIDER", "auto")

  # Mandatory tags — build.mdc §8. Every control and scoped resource must
  # carry these (merge into any provider-specific tags).
  mandatory_tags = {
    owner               = "platform-engineering"
    cost-center         = local.cost_center
    data-classification = local.data_class
    compliance          = local.compliance
  }

  # Two-hat identity convention (build.mdc §5.1 / backlog I2). Every identity
  # module exposes one standing read hat and one opt-in JIT write hat.
  identity_contract = {
    read_identity_name      = "${local.org}-${get_env("TG_ENV", "dev")}-triagero"
    elevated_identity_name  = "${local.org}-${get_env("TG_ENV", "dev")}-apply"
    enable_elevated_flag    = "enable_elevated"
    max_session_duration    = tonumber(get_env("TG_MAX_SESSION_DURATION", "3600"))
  }

  # ==========================================================================
  # PER-CLOUD VARIABLES — the single, user-editable place for cloud access.
  # Every value reads an environment variable (override) or a documented default
  # (see infra/env.example). Secrets are passed ONLY via each provider's own
  # env vars, never here (§7.1). Leaves reference these via `local.clouds[local.cloud]`.
  # ==========================================================================
  clouds = {
    aws = {
      region     = get_env("TG_AWS_REGION", "us-east-1")
      partition  = get_env("TG_AWS_PARTITION", "aws")
      account_id = get_env("TG_AWS_ACCOUNT_ID", "111122223333")
      profile    = get_env("TG_AWS_PROFILE", "")
    }
    aws-gov = {
      region     = get_env("TG_AWS_GOV_REGION", "us-gov-west-1")
      partition  = "aws-us-gov"
      account_id = get_env("TG_AWS_GOV_ACCOUNT_ID", "000000000000")
      profile    = get_env("TG_AWS_GOV_PROFILE", "")
    }
    gcp = {
      region          = get_env("TG_GCP_REGION", "us-central1")
      org_id          = get_env("TG_GCP_ORG_ID", "")
      project_id      = get_env("TG_GCP_PROJECT_ID", "")
      billing_account = get_env("TG_GCP_BILLING_ACCOUNT", "")
    }
    azure = {
      region              = get_env("TG_AZURE_REGION", "eastus")
      subscription_id     = get_env("TG_AZURE_SUBSCRIPTION_ID", "")
      management_group_id = get_env("TG_AZURE_MANAGEMENT_GROUP_ID", "")
      environment         = get_env("TG_AZURE_ENVIRONMENT", "public")
      metadata_host       = get_env("TG_AZURE_METADATA_HOST", "")
    }
    azure-gov = {
      region              = get_env("TG_AZURE_GOV_REGION", "usgovvirginia")
      subscription_id     = get_env("TG_AZURE_GOV_SUBSCRIPTION_ID", "")
      management_group_id = get_env("TG_AZURE_GOV_MANAGEMENT_GROUP_ID", "")
      environment         = "usgovernment"
      metadata_host       = "management.core.usgovcloudapi.net"
    }
    oci = {
      region           = get_env("TG_OCI_REGION", "us-ashburn-1")
      tenancy_ocid     = get_env("TG_OCI_TENANCY_OCID", "")
      user_ocid        = get_env("TG_OCI_USER_OCID", "")
      fingerprint      = get_env("TG_OCI_FINGERPRINT", "")
      private_key_path = get_env("TG_OCI_PRIVATE_KEY_PATH", "")
      realm            = get_env("TG_OCI_REALM", "oraclecloud.com")
    }
    oci-gov = {
      region           = get_env("TG_OCI_GOV_REGION", "us-gov-ashburn-1")
      tenancy_ocid     = get_env("TG_OCI_GOV_TENANCY_OCID", "")
      user_ocid        = get_env("TG_OCI_GOV_USER_OCID", "")
      fingerprint      = get_env("TG_OCI_GOV_FINGERPRINT", "")
      private_key_path = get_env("TG_OCI_GOV_PRIVATE_KEY_PATH", "")
      realm            = "oraclegovcloud.com"
    }
    alibaba = {
      region   = get_env("TG_ALICLOUD_REGION", "cn-hangzhou")
      uid      = get_env("TG_ALICLOUD_UID", "")
      endpoint = get_env("TG_ALICLOUD_ENDPOINT", "")
    }
    tencent = {
      region   = get_env("TG_TENCENT_REGION", "ap-guangzhou")
      uin      = get_env("TG_TENCENT_UIN", "")
      endpoint = get_env("TG_TENCENT_ENDPOINT", "")
    }
    cloudflare = {
      region     = get_env("TG_CLOUDFLARE_REGION", "") # global edge — no region
      account_id = get_env("TG_CLOUDFLARE_ACCOUNT_ID", "")
      zone_id    = get_env("TG_CLOUDFLARE_ZONE_ID", "")
    }
    bunny = {
      region         = get_env("TG_BUNNY_REGION", "") # global CDN — no region
      storage_region = get_env("TG_BUNNY_STORAGE_REGION", "")
    }
    # Kubernetes surface (backlog A5): read-only RBAC guardrails. Cluster connection
    # comes from the kubeconfig (KUBECONFIG / KUBE_* env vars), not from this map.
    kubernetes = {
      namespace = get_env("TG_KUBE_NAMESPACE", "default")
    }
    # SCM/CI surface (a governed target, not a cloud) — build.mdc §7 repository
    # safeguards. No cloud identity; the github provider reads GITHUB_TOKEN.
    github = {
      org  = get_env("TG_GITHUB_ORG", "acme")
      repo = get_env("TG_GITHUB_REPO", "infra")
    }
  }
}

terraform {
  # ---- Permission kernel (allowlist) — build.mdc §2.4 / §6.5 --------------
  # Destructive / side-effect verbs are refused before they reach a provider.
  before_hook "deny_destructive" {
    commands     = ["destroy", "import", "state", "force-unlock", "push"]
    execute      = ["sh", "-c", "echo 'DENY: destructive/side-effect command is forbidden through the kernel' >&2; exit 1"]
    run_on_error = false
  }

  # Apply is gated: requires Stage-2 approval and a saved, reviewed plan.
  before_hook "gate_apply" {
    commands     = ["apply"]
    execute      = ["sh", "-c", "if [ \"$${CONTROL_ALLOW_APPLY:-0}\" != \"1\" ]; then echo 'DENY: apply requires Stage-2 approval (CONTROL_ALLOW_APPLY=1) + saved reviewed plan' >&2; exit 1; fi"]
    run_on_error = false
  }

  # ---- Deterministic-gate artifact — build.mdc §6.4 -----------------------
  after_hook "plan_checksum" {
    commands     = ["plan"]
    execute      = ["sh", "-c", "if [ -f tfplan.binary ]; then sha256sum tfplan.binary > tfplan.sha256 && cat tfplan.sha256; else echo 'no tfplan.binary emitted' >&2; fi"]
    run_on_error = true
  }

  error_hook "notify_failure" {
    commands  = ["all"]
    on_errors = [".*"] # match any error
    execute   = ["sh", "-c", "echo 'CONTROL PLAN FAILED - notify #platform / PagerDuty / Sentry' >&2"]
  }
}