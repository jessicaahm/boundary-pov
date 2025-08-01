provider "azurerm" {
  features {}
}

provider "azuread" {}

# Random ID for unique naming
resource "random_id" "boundary_suffix" {
  byte_length = 4
}

# Data source for current client configuration
data "azuread_client_config" "current" {}

# Data source for current Azure client configuration
data "azurerm_client_config" "current" {}

# Azure AD Application with callback URL
resource "azuread_application" "boundary_app" {
  display_name = "boundary-${random_id.boundary_suffix.hex}"
  owners       = [data.azuread_client_config.current.object_id]

  web {
    homepage_url = "https://boundary.example.com"
    redirect_uris = [
      "https://6a8ed9f8-d825-4274-a47e-afea7a6b1b0e.boundary.hashicorp.cloud/v1/auth-methods/oidc:authenticate:callback"
    ]

    implicit_grant {
      access_token_issuance_enabled = false
      id_token_issuance_enabled     = true
    }
  }
}

# Service Principal for the application
resource "azuread_service_principal" "boundary_sp" {
  client_id                    = azuread_application.boundary_app.client_id
  app_role_assignment_required = false #should be set to true
  owners                       = [data.azuread_client_config.current.object_id]
}

# Application password/secret
resource "azuread_application_password" "boundary_app_secret" {
  application_id = azuread_application.boundary_app.id
  display_name   = "Boundary Application Secret"
  end_date       = "2025-12-31T23:59:59Z"
}

# Outputs
output "azure_application_id" {
  value       = azuread_application.boundary_app.client_id
  description = "The Application (Client) ID of the Azure AD app"
}

output "azure_application_object_id" {
  value       = azuread_application.boundary_app.object_id
  description = "The Object ID of the Azure AD app"
}

output "azure_client_secret" {
  value       = azuread_application_password.boundary_app_secret.value
  description = "The client secret for the Azure AD app"
  sensitive   = true
}

output "azure_tenant_id" {
  value       = data.azuread_client_config.current.tenant_id
  description = "The Azure tenant ID"
}

output "azure_subscription_id" {
  value       = data.azurerm_client_config.current.subscription_id
  description = "The Azure subscription ID"
}

output "issuer_url" {
  value       = "https://login.microsoftonline.com/${data.azuread_client_config.current.tenant_id}/v2.0"
  description = "The OIDC issuer URL for Azure AD"
}

output "callback_url" {
  value       = "https://6a8ed9f8-d825-4274-a47e-afea7a6b1b0e.boundary.hashicorp.cloud/v1/auth-methods/oidc:authenticate:callback"
  description = "The callback URL configured for the application"
}
