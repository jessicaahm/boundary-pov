terraform {
  required_providers {
    boundary = {
      source  = "hashicorp/boundary"
      version = "1.3.1"
    }
    azapi = {
      source  = "azure/azapi"
      version = "~>1.5"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0.2"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

variable "boundary_addr" { # update me 
  type = string
  default = "https://9816e9a2-e85e-4049-9e81-94525d6fb861.boundary.hashicorp.cloud"
}

variable "auth_method_id" {  #update me
  type = string
  default = "ampw_kZmAfMIHL5"
}

variable "password_auth_method_login_name" {  #update me
  type = string 
  default = "boundary" 
}

variable "password_auth_method_password" {  #update me
  type = string
  default = "P@ssw0rd123"
}

variable "object_id" {  #update me
  type = string
  default = "0d19635b-4df1-4725-aa59-574ec98b6330"
}

# Data sources for Azure configuration
#data "azuread_client_config" "current" {}

provider "boundary" {
  addr                            = var.boundary_addr
  auth_method_id                  = var.auth_method_id  
  password_auth_method_login_name = var.password_auth_method_login_name          
  password_auth_method_password   = var.password_auth_method_password          
}

# Create new scope in boundary
resource "boundary_scope" "org" {
  scope_id                 = "global"
  name                     = "boundary_pov"
  description              = "demonstration for boundary"
  auto_create_default_role = true
  auto_create_admin_role   = true
}

# Create a project for Azure
resource "boundary_scope" "project" {
  name             = "AZURE_Projects"
  description      = "Acces Azure resources"

  # scope_id is taken from the org resource defined for 'IT_Support'
  scope_id                 = boundary_scope.org.id
  auto_create_admin_role   = true
  auto_create_default_role = true
}

# Create a new Auth methods OIDC in boundary
resource "boundary_auth_method_oidc" "provider" {
  name                 = "Azure"
  description          = "OIDC auth method for Azure"
  scope_id             = "global"                  # updateme (a different scope should be used for production)
  issuer               = "https://login.microsoftonline.com/${data.azuread_client_config.current.tenant_id}/v2.0"   # Direct reference
  client_id            = azuread_application.boundary_app.client_id   # Application Client ID
  client_secret        = azuread_application_password.boundary_app_secret.value     # Client Secret Value
  signing_algorithms   = ["RS256"]
  api_url_prefix       = var.boundary_addr        
  is_primary_for_scope = true
  state                = "active-public"
  
}

resource "boundary_account_oidc" "oidc_user" {
  name           = "user1"
  description    = "OIDC account for user created"
  auth_method_id = boundary_auth_method_oidc.provider.id
  issuer  = "https://login.microsoftonline.com/${data.azuread_client_config.current.tenant_id}/v2.0"  # updateme
  subject = var.object_id
}

# Add a boundary managed group for OIDC
resource "boundary_managed_group" "oidc_group" {
  name           = "Azure"
  description    = "OIDC managed group for Azure"
  auth_method_id = boundary_auth_method_oidc.provider.id
  filter         = "\"hashicorp.services\" in \"/userinfo/email\""
}

# Add roles and assigned it to the managed group
resource "boundary_role" "oidc_role" {
  name          = "List and Read"
  description   = "List and read role"
  principal_ids = [boundary_managed_group.oidc_group.id]
  grant_strings = ["ids=*;type=role;actions=list,read"]
  scope_id      = "global"
}

# Create boundary host catalog for Azure
resource "boundary_host_catalog_plugin" "azure_host_catalog" {
  name        = "Azure Catalog"
  description = "Azure Host Catalog"
  scope_id    = boundary_scope.project.id
  plugin_name = "azure"

  attributes_json = jsonencode({
    "tenant_id"                   = data.azuread_client_config.current.tenant_id
    "subscription_id"             = data.azurerm_client_config.current.subscription_id
    "client_id"                   = azuread_application.boundary_app.client_id
    "disable_credential_rotation" = true
  })
  
  secrets_json = jsonencode({
    "secret_value" = azuread_application_password.boundary_app_secret.value
  })
}

# Create a host set to connect with Azure
  resource "boundary_host_set_plugin" "azure_host_set" {
  name        = "Azure Set"
  description = "Azure Host Set"
  host_catalog_id  = boundary_host_catalog_plugin.azure_host_catalog.id
  attributes_json = jsonencode({
    "filter" = "tagName eq 'service-type' and tagValue eq 'database'" })
}

# Create target using dynamic host set
resource "boundary_target" "azure_database_target" {
  type                     = "ssh"
  name                     = "Azure Database Target"
  description              = "Target for dynamically discovered Azure database VMs"
  scope_id                 = boundary_scope.project.id
  session_connection_limit = -1
  default_port             = 22
  host_source_ids = [
    boundary_host_set_plugin.azure_host_set.id
  ]
}

# Create static host catalog
resource "boundary_host_catalog_static" "devops" {
  name        = "Static Host Catalog"
  description = "Static Host Catalog"
  scope_id    = boundary_scope.project.id
}

resource "boundary_host_static" "ubuntu" {
  name            = "ubuntu"
  description     = "Ubuntu host"
  address         = "10.0.2.5"
  host_catalog_id = boundary_host_catalog_static.devops.id
}

resource "boundary_host_set_static" "ubuntu-machines" {
  name            = "ubuntu-machines"
  description     = "Host set for ubuntu"
  host_catalog_id = boundary_host_catalog_static.devops.id
  host_ids = [
      boundary_host_static.ubuntu.id
  ]
}

# Define target
resource "boundary_target" "ubuntu" {
  type                     = "ssh"
  name                     = "ubuntu"
  description              = "Ubuntu target"
  scope_id                 = boundary_scope.project.id
  session_connection_limit = -1
  default_port             = 22
  host_source_ids = [
    boundary_host_set_static.ubuntu-machines.id
  ]
}

# Create password account for the user
resource "boundary_account_password" "boundary_user_account" {
  name           = "boundary-user-account"
  description    = "Password account for boundary user"
  login_name     = "boundary-user"
  password       = var.password_auth_method_password
  auth_method_id = var.auth_method_id
}

# Create a user for password auth method
resource "boundary_user" "boundary_user" {
  name        = "boundary-user"
  description = "Boundary user for demonstration"
  scope_id    = "global"
  account_ids = [
        boundary_account_password.boundary_user_account.id
      ]
}

# Create a role for the user with appropriate permissions
resource "boundary_role" "user_role" {
  name         = "User Role"
  description  = "Role for regular boundary users"
  principal_ids = [boundary_user.boundary_user.id]
  grant_strings = [
    "ids=*;type=target;actions=authorize-session",
    "ids=*;type=role;actions=list,read"
  ]
  scope_id = "global"

  grant_scope_ids = [ "descendants" ]
}

output "boundary_user_id" {
  value = boundary_user.boundary_user.id
  description = "The ID of the Boundary user created"
}

output "boundary_user_account_id" {
  value = boundary_account_password.boundary_user_account.id
  description = "The ID of the password account for the boundary user"
}

output "role-id" {
  value = boundary_role.oidc_role.id
}

output "boundary_auth_method_id" {
  value = boundary_auth_method_oidc.provider.id
  description = "The ID of the OIDC auth method created in Boundary"
}

output "boundary_oidc_account_id" {
  value = boundary_account_oidc.oidc_user.id
  description = "The ID of the OIDC account created in Boundary"
}

output "managed-group-id" {
  value = boundary_managed_group.oidc_group.id
}

output "scope-id" {
  value = boundary_scope.org.id
  description = "The ID of the Boundary scope created"
}

output "azure_database_target_id" {
  value = boundary_target.azure_database_target.id
  description = "The ID of the Azure database target using dynamic host discovery"
}

output "project_scope_id" {
  value = boundary_scope.project.id
  description = "The ID of the Boundary project scope created"
}