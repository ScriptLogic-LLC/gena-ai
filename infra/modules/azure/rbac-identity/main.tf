# Azure RBAC identity (backlog A4 / build.mdc §3.6): app registration + service
# principal using a keyless GitHub OIDC federated credential — no client secret.
# Reader + Monitoring Reader (read-only); opt-in elevated write SP.

locals {
  # Accept a bare UUID (what infra/root.hcl supplies) or a full /subscriptions/<uuid> ID;
  # blindly prefixing produced "/subscriptions//subscriptions/<uuid>" for the latter.
  subscription_scope = startswith(var.subscription_id, "/") ? var.subscription_id : "/subscriptions/${var.subscription_id}"
}

resource "azuread_application" "read" {
  display_name = "${var.org}-${var.env}-triagero"
}

resource "azuread_service_principal" "read" {
  client_id = azuread_application.read.client_id
}

resource "azuread_application_federated_identity_credential" "read" {
  application_id = azuread_application.read.id
  display_name   = "github-oidc-read"
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "repo:${var.github_org}/${var.github_repo}:${var.read_subject_pattern}"
}

resource "azurerm_role_assignment" "read_reader" {
  scope                = local.subscription_scope
  role_definition_name = "Reader"
  principal_id         = azuread_service_principal.read.object_id
}

resource "azurerm_role_assignment" "read_monitoring" {
  scope                = local.subscription_scope
  role_definition_name = "Monitoring Reader"
  principal_id         = azuread_service_principal.read.object_id
}

# --- ELEVATED WRITE identity (opt-in) -----------------------------------------
resource "azuread_application" "write" {
  count        = var.enable_elevated ? 1 : 0
  display_name = "${var.org}-${var.env}-apply"
}

resource "azuread_service_principal" "write" {
  count     = var.enable_elevated ? 1 : 0
  client_id = azuread_application.write[0].client_id
}

resource "azuread_application_federated_identity_credential" "write" {
  count          = var.enable_elevated ? 1 : 0
  application_id = azuread_application.write[0].id
  display_name   = "github-oidc-write"
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "repo:${var.github_org}/${var.github_repo}:${var.write_subject_pattern}"
}

resource "azurerm_role_assignment" "write" {
  count                = var.enable_elevated ? 1 : 0
  scope                = local.subscription_scope
  role_definition_name = var.elevated_role_name
  principal_id         = azuread_service_principal.write[0].object_id
}

resource "terraform_data" "guard" {
  input = var.subscription_id

  lifecycle {
    precondition {
      condition     = var.expected_subscription_id == null || var.subscription_id == var.expected_subscription_id
      error_message = "Refusing to run against a different Azure subscription (self-guarding, I1)."
    }
  }
}
